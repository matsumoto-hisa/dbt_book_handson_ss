#!/usr/bin/env python3
"""dbt モデル / テスト / マクロの SQL を PostgreSQL 方言から T-SQL へ変換する補助ツール。

サンプルデータ用の tools/pg_to_tsql_data.py と違い、こちらは
「機械的に置き換えられる方言差」だけを対象にする。ロジックの読み替えが
必要な箇所（真偽値の扱い、array_agg、正規表現など）は**意図的に変換せず、
検出して報告する**。人間が判断すべきものを自動で書き換えないため。

置き換える対象:
    extract(<part> from x)              -> datepart(<part>, x)
    date_part('<part>', x)              -> datepart(<part>, x)
    extract(epoch from (a - b))         -> datediff(second, b, a)
    extract(dow from x)                 -> datediff(day, '1900-01-07', x) % 7
    date_trunc('<unit>', x)             -> datetrunc(<unit>, x)
    stddev(x)                           -> stdev(x)
    current_date                        -> cast(sysdatetime() as date)
    current_timestamp                   -> sysdatetimeoffset()
    x ± interval '<n> <unit>'           -> dateadd(<unit>, ±n, x)
    x::<type>                           -> cast(x as <T-SQL 型>)

文字列リテラルの中は一切書き換えない（'table::customer' のような値を壊さないため）。

使い方:
    python3 tools/pg_to_tsql_sql.py <ファイル|ディレクトリ> [...]
    python3 tools/pg_to_tsql_sql.py --check <ファイル|ディレクトリ> [...]   # 変換せず調査のみ
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys

# 手作業での判断が要るため自動変換しない構文。見つけたら報告する。
NEEDS_HUMAN = {
    "array_agg": "T-SQL に配列型は無い。row_number() などで意味を書き直す必要がある",
    "nulls first": "T-SQL の order by に nulls first/last は無い。並べ替えキーを足して表現する",
    "nulls last": "T-SQL の order by に nulls first/last は無い。並べ替えキーを足して表現する",
    "~*": "T-SQL に正規表現は無い。like で書き直す必要がある",
    "!~": "T-SQL に正規表現は無い。like で書き直す必要がある",
    "ilike": "T-SQL の like は照合順序で大小同一視されるため ilike は不要（要確認）",
    "generate_series": "SQL Server 2022 の generate_series は引数仕様が異なる",
    "percentile_cont": "T-SQL では within group (order by ...) の構文になる",
    "distinct on": "T-SQL に distinct on は無い。row_number() で書き直す",
}

CAST_TYPES = {
    "timestamptz": "datetimeoffset",
    "timestamp": "datetime2",
    "date": "date",
    "text": "nvarchar(max)",
    "varchar": "nvarchar(max)",
    "decimal": "decimal(18, 6)",
    "numeric": "decimal(18, 6)",
    "int": "int",
    "integer": "int",
    "bigint": "bigint",
    "boolean": "bit",
}

INTERVAL_UNITS = {
    "year": "year", "years": "year",
    "month": "month", "months": "month",
    "week": "week", "weeks": "week",
    "day": "day", "days": "day",
    "hour": "hour", "hours": "hour",
    "minute": "minute", "minutes": "minute",
    "second": "second", "seconds": "second",
}

# PostgreSQL の extract 単位 -> T-SQL の datepart 単位
DATE_PARTS = {
    "year": "year", "month": "month", "day": "day", "hour": "hour",
    "minute": "minute", "second": "second", "quarter": "quarter",
    "doy": "dayofyear", "dayofyear": "dayofyear",
    "week": "iso_week",
}


def map_outside_strings(text: str, fn) -> str:
    """文字列リテラルの外側だけに fn を適用する。"""
    out = []
    i = 0
    while i < len(text):
        if text[i] == "'":
            j = i + 1
            while j < len(text):
                if text[j] == "'":
                    if j + 1 < len(text) and text[j + 1] == "'":
                        j += 2
                        continue
                    break
                j += 1
            out.append(text[i : j + 1])
            i = j + 1
        else:
            j = i
            while j < len(text) and text[j] != "'":
                j += 1
            out.append(fn(text[i:j]))
            i = j
    return "".join(out)


def expr_start(text: str, end: int) -> int:
    """text[:end] の末尾にある 1 つの式の開始位置を返す（括弧の対応を数える）。"""
    j = end
    while j > 0 and text[j - 1].isspace():
        j -= 1
    if j > 0 and text[j - 1] == ")":
        depth = 0
        k = j - 1
        while k >= 0:
            if text[k] == ")":
                depth += 1
            elif text[k] == "(":
                depth -= 1
                if depth == 0:
                    break
            k -= 1
        if k < 0:
            raise ValueError("括弧が閉じていない")
        start = k
        while start > 0 and (text[start - 1].isalnum() or text[start - 1] in "_."):
            start -= 1
        return start
    # Jinja の出力式 {{ ... }} は 1 つの式として扱う。
    # ここを識別子と同じ扱いにすると {{ column_name }}::text の変換で
    # 中括弧の内側を切り取ってしまい、テンプレートが壊れる。
    if j >= 2 and text[j - 2 : j] == "}}":
        k = text.rfind("{{", 0, j - 2)
        if k < 0:
            raise ValueError("Jinja 式の開始 {{ が見つからない")
        return k

    k = j
    while k > 0 and (text[k - 1].isalnum() or text[k - 1] in "_."):
        k -= 1
    if k == j:
        raise ValueError("式を解釈できない")
    return k


def convert_extract(text: str) -> str:
    """extract(<part> from <expr>) を datepart / datediff に置き換える。"""
    pattern = re.compile(r"\bextract\s*\(\s*([a-z_]+)\s+from\s+", re.IGNORECASE)
    while True:
        m = pattern.search(text)
        if m is None:
            return text
        part = m.group(1).lower()
        # 対応する閉じ括弧を探す
        depth = 1
        i = m.end()
        while i < len(text) and depth > 0:
            if text[i] == "(":
                depth += 1
            elif text[i] == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        if depth != 0:
            raise ValueError(f"extract の括弧が閉じていない: {text[m.start():m.start()+80]}")
        inner = text[m.end():i].strip()

        if part == "epoch":
            # extract(epoch from (a - b)) -> datediff(second, b, a)
            body = inner[1:-1].strip() if inner.startswith("(") and inner.endswith(")") else inner
            parts = split_top_minus(body)
            if parts is None:
                raise ValueError(f"extract(epoch from ...) を解釈できない: {inner[:80]}")
            left, right = parts
            replacement = f"datediff(second, {right.strip()}, {left.strip()})"
        elif part == "dow":
            # PostgreSQL の dow は 0=日曜。datepart(weekday, ...) は DATEFIRST 依存で
            # ずれるため、日曜である 1900-01-07 起点の経過日数で表す。
            replacement = f"datediff(day, '1900-01-07', {inner}) % 7"
        else:
            tsql_part = DATE_PARTS.get(part)
            if tsql_part is None:
                raise ValueError(f"未知の extract 単位: {part}")
            replacement = f"datepart({tsql_part}, {inner})"

        text = text[: m.start()] + replacement + text[i + 1 :]


def split_top_minus(text: str):
    """最上位の ' - ' で 2 つに割る（括弧の中は無視）。"""
    depth = 0
    for i, ch in enumerate(text):
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        elif ch == "-" and depth == 0 and i > 0:
            return text[:i], text[i + 1 :]
    return None


def convert_date_part(text: str) -> str:
    """date_part('<part>', x) を datepart(<part>, x) に置き換える。

    extract(<part> from x) と同義の PostgreSQL 関数。
    dow は extract と同じく DATEFIRST 非依存の式に展開する。
    """
    pattern = re.compile(r"\bdate_part\s*\(\s*'([a-z_]+)'\s*,\s*", re.IGNORECASE)
    while True:
        m = pattern.search(text)
        if m is None:
            return text
        part = m.group(1).lower()
        depth = 1
        i = m.end()
        while i < len(text) and depth > 0:
            if text[i] == "(":
                depth += 1
            elif text[i] == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        if depth != 0:
            raise ValueError(f"date_part の括弧が閉じていない: {text[m.start():m.start()+80]}")
        inner = text[m.end():i].strip()
        if part == "dow":
            replacement = f"datediff(day, '1900-01-07', {inner}) % 7"
        else:
            tsql_part = DATE_PARTS.get(part)
            if tsql_part is None:
                raise ValueError(f"未知の date_part 単位: {part}")
            replacement = f"datepart({tsql_part}, {inner})"
        text = text[: m.start()] + replacement + text[i + 1 :]


def convert_date_trunc(text: str) -> str:
    return re.sub(
        r"\bdate_trunc\s*\(\s*'([a-z]+)'\s*,",
        lambda m: f"datetrunc({m.group(1)},",
        text,
        flags=re.IGNORECASE,
    )


def convert_now(text: str) -> str:
    text = re.sub(r"\bcurrent_timestamp\b", "sysdatetimeoffset()", text, flags=re.IGNORECASE)
    text = re.sub(r"\bnow\s*\(\s*\)", "sysdatetimeoffset()", text, flags=re.IGNORECASE)
    text = re.sub(r"\bcurrent_date\b", "cast(sysdatetime() as date)", text, flags=re.IGNORECASE)
    return text


def convert_stddev(text: str) -> str:
    return re.sub(r"\bstddev\s*\(", "stdev(", text, flags=re.IGNORECASE)


def convert_intervals(text: str) -> str:
    pattern = re.compile(
        r"(?P<lhs>cast\s*\([^()]*(?:\([^()]*\)[^()]*)*\)"
        r"|sysdatetimeoffset\s*\(\s*\)"
        r"|current_timestamp|current_date"
        r"|[A-Za-z_][A-Za-z0-9_.]*)"
        r"\s*(?P<sign>[-+])\s*interval\s*'(?P<spec>[^']*)'",
        re.IGNORECASE,
    )

    def repl(m: re.Match) -> str:
        lhs, sign, spec = m.group("lhs"), m.group("sign"), m.group("spec")
        parts = re.findall(r"(\d+)\s*([A-Za-z]+)", spec)
        if not parts:
            raise ValueError(f"解釈できない interval: interval '{spec}'")
        expr = lhs
        for n, unit in parts:
            tsql_unit = INTERVAL_UNITS.get(unit.lower())
            if tsql_unit is None:
                raise ValueError(f"未知の interval 単位: {unit}")
            amount = f"-{n}" if sign == "-" else n
            expr = f"dateadd({tsql_unit}, {amount}, {expr})"
        return expr

    prev = None
    while prev != text:
        prev = text
        text = pattern.sub(repl, text)
    return text


def convert_casts(text: str) -> str:
    type_re = re.compile(r"::([A-Za-z_][A-Za-z0-9_]*)(\s*\(\s*\d+\s*(?:,\s*\d+\s*)?\))?")
    while True:
        m = type_re.search(text)
        if m is None:
            return text
        pgtype = m.group(1).lower()
        size = (m.group(2) or "").strip()
        tsql = CAST_TYPES.get(pgtype)
        if tsql is None:
            raise ValueError(f"未知のキャスト型: ::{pgtype}")
        if size:
            tsql = f"{pgtype if pgtype not in ('numeric',) else 'decimal'}{size}"
        start = expr_start(text, m.start())
        j = m.start()
        while j > 0 and text[j - 1].isspace():
            j -= 1
        expr = text[start:j]
        text = text[:start] + f"cast({expr} as {tsql})" + text[m.end():]


def convert(text: str) -> str:
    """PostgreSQL 方言を T-SQL に変換する。

    処理順に理由がある。

    1. interval / date_trunc / extract は構文自体が文字列リテラルを含む
       （interval '7 days' など）。文字列の外側だけを見る処理に掛けると
       リテラルの境界で式が分断されて一致しなくなる。よって全文に対して先に適用する。
       これらのパターンは十分に限定的なので、値としての文字列を誤爆する心配は薄い。
    2. current_date / stddev / :: キャストは、値としての文字列
       （'table::customer' など）を壊してはならないため、
       文字列リテラルの外側だけに適用する。
    """
    text = convert_intervals(text)
    text = convert_date_trunc(text)
    text = convert_extract(text)
    text = convert_date_part(text)

    def body(seg: str) -> str:
        seg = convert_stddev(seg)
        seg = convert_now(seg)
        seg = convert_casts(seg)
        return seg

    return map_outside_strings(text, body)


def find_manual_items(text: str) -> list[str]:
    found = []
    lowered = map_outside_strings(text.lower(), lambda s: s)
    for needle, note in NEEDS_HUMAN.items():
        if needle in lowered:
            found.append(f"{needle}: {note}")
    return found


def iter_files(targets: list[str]):
    for t in targets:
        p = pathlib.Path(t)
        if p.is_dir():
            yield from sorted(p.rglob("*.sql"))
        else:
            yield p


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("targets", nargs="+")
    ap.add_argument("--check", action="store_true", help="変換せず、要対応箇所の報告のみ行う")
    args = ap.parse_args()

    failures = 0
    for f in iter_files(args.targets):
        src = f.read_text(encoding="utf-8")
        manual = find_manual_items(src)
        try:
            out = convert(src)
        except ValueError as e:
            print(f"[ERR ] {f}: {e}")
            failures += 1
            continue
        changed = out != src
        if manual:
            print(f"[要対応] {f}")
            for note in manual:
                print(f"         - {note}")
        if args.check:
            if changed:
                print(f"[変換対象] {f}")
        elif changed:
            f.write_text(out, encoding="utf-8")
            print(f"[変換] {f}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
