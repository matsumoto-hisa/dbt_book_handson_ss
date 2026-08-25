#!/usr/bin/env python3
"""PostgreSQL のサンプルデータ INSERT 文を SQL Server (T-SQL) 用に変換する。

本リポジトリのハンズオン用サンプルデータは
「INSERT INTO tbl (cols) VALUES (...), (...);」の形式で、
主キーは PostgreSQL の IDENTITY に採番させ、FK は採番結果 (1, 2, 3, ...) を
直接参照している。

SQL Server は複数行 INSERT における IDENTITY の採番順を保証しないため、
そのまま流すと FK の指す先がずれる危険がある。そこで本スクリプトは
主キー列を明示的に補い、SET IDENTITY_INSERT で投入する形へ書き換える。

併せて以下を変換する。

  * SET search_path = 'zakka_mall';  → 削除（USE + スキーマ修飾で代替）
  * INSERT INTO tbl                  → INSERT INTO zakka_mall.tbl
  * "order"                          → [order]
  * 文字列リテラル 'x'               → N'x'（日本語が '?' に化けるのを防ぐ）
  * TRUE / FALSE                     → 1 / 0（T-SQL に真偽値型は無い）
  * 1000 行を超える VALUES           → 1000 行ごとに INSERT 文を分割
                                       （T-SQL の複数行 VALUES 上限）

主キーの採番は「そのテーブルの現在の最大値 + 連番」とする。
04_quality_issues_data.sql のように既存データへ追加投入するファイルでは
1 から振り直すと主キーが衝突するため、PostgreSQL の IDENTITY の
継続採番と同じ絶対値になるようにしている。
  * x::timestamptz                   → CAST(x AS DATETIMEOFFSET)
  * ALTER TABLE t DISABLE TRIGGER    → スキーマ修飾のみ付与（構文は T-SQL と同じ）
  * CURRENT_DATE                     → CAST(SYSDATETIME() AS DATE)
  * CURRENT_TIMESTAMP                → SYSDATETIMEOFFSET()
  * x - INTERVAL '3 months'          → DATEADD(month, -3, x)
  * (日付式)::date + 5               → DATEADD(day, 5, CAST(日付式 AS DATE))
  * (日付式)::date + TIME '10:15:00' → DATEADD(second, ..., CAST(日付式 AS DATETIME2))
  * SELECT pg_catalog.set_config(...) → 削除（USE + スキーマ修飾で代替）

重要: 本スクリプトは「解釈できなかった文を黙って捨てない」。
INSERT 以外の文（サンプルデータの日付を過去に固定する UPDATE など）も
必ず出力に含め、変換規則を持たない構文に出会ったら例外で停止する。
これらの UPDATE は SCD Type 2 の valid_from を注文日より過去にするために
必須で、落とすと dim/fct の期間マッチ JOIN が全滅する（実際に一度やらかした）。

使い方:
    python3 tools/pg_to_tsql_data.py <入力.sql> <出力.sql> [--database dbt_demo]
"""

from __future__ import annotations

import argparse
import pathlib
import re
import sys

# テーブルごとの主キー列名。IDENTITY_INSERT で明示投入するために使う。
PRIMARY_KEYS = {
    # chapter5 / appendixA で使うテーブル
    "product_category": "category_id",
    "order_header": "order_id",
    "order_detail": "order_detail_id",
    # chapter4 で使うテーブル
    "category": "category_id",
    "supplier": "supplier_id",
    "customer": "customer_id",
    "customer_address": "address_id",
    "product": "product_id",
    "inventory": "inventory_id",
    "order": "order_id",
    "order_item": "order_item_id",
    "payment": "payment_id",
    "shipment": "shipment_id",
}

MAX_ROWS_PER_INSERT = 1000

INSERT_RE = re.compile(
    r'INSERT\s+INTO\s+("?)(?P<table>[A-Za-z_][A-Za-z0-9_]*)\1\s*\((?P<cols>[^)]*)\)\s*VALUES',
    re.IGNORECASE,
)


def split_top_level_tuples(body: str) -> list[str]:
    """VALUES 句の本体を、括弧の対応と文字列リテラルを尊重して行タプルに分割する。

    素朴な split(',') では文字列中のカンマ（住所や JSON）で誤爆するため、
    1 文字ずつ走査して深さを追う。
    """
    tuples: list[str] = []
    depth = 0
    in_string = False
    start = -1
    i = 0
    while i < len(body):
        ch = body[i]
        if in_string:
            if ch == "'":
                # '' は文字列中のエスケープされた単一引用符
                if i + 1 < len(body) and body[i + 1] == "'":
                    i += 2
                    continue
                in_string = False
        elif ch == "'":
            in_string = True
        elif ch == "(":
            if depth == 0:
                start = i
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                tuples.append(body[start : i + 1])
        i += 1
    if depth != 0 or in_string:
        raise ValueError("VALUES 句の括弧または引用符が閉じていない")
    return tuples


def to_tsql_literals(text: str) -> str:
    """文字列リテラルへ N 接頭辞を付け、真偽値リテラルを 1 / 0 に置き換える。

    文字列の内側は一切書き換えない（'true' という商品名などを壊さないため）。
    """
    out: list[str] = []
    i = 0
    while i < len(text):
        ch = text[i]
        if ch == "'":
            # 直前が N なら二重付与しない
            if out and out[-1] in ("N", "n"):
                out.append(ch)
            else:
                out.append("N'")
            i += 1
            while i < len(text):
                if text[i] == "'":
                    if i + 1 < len(text) and text[i + 1] == "'":
                        out.append("''")
                        i += 2
                        continue
                    out.append("'")
                    i += 1
                    break
                out.append(text[i])
                i += 1
            continue
        out.append(ch)
        i += 1
    joined = "".join(out)
    # 文字列の外側にだけ残った TRUE / FALSE を BIT に置き換える
    joined = re.sub(r"(?<![\w'])TRUE(?![\w'])", "1", joined, flags=re.IGNORECASE)
    joined = re.sub(r"(?<![\w'])FALSE(?![\w'])", "0", joined, flags=re.IGNORECASE)
    return joined


def quote_ident(name: str) -> str:
    return f"[{name}]"


def split_statements(text: str) -> list[str]:
    """文字列リテラルを尊重しつつ、セミコロン区切りで文に分割する。"""
    stmts: list[str] = []
    depth = 0
    in_string = False
    start = 0
    i = 0
    while i < len(text):
        ch = text[i]
        if in_string:
            if ch == "'":
                if i + 1 < len(text) and text[i + 1] == "'":
                    i += 2
                    continue
                in_string = False
        elif ch == "'":
            in_string = True
        elif ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        elif ch == ";" and depth == 0:
            stmts.append(text[start:i])
            start = i + 1
        i += 1
    tail = text[start:]
    if tail.strip():
        stmts.append(tail)
    return stmts


def strip_comments(stmt: str) -> str:
    """先頭のコメント行だけを落として、文の本体を判定できるようにする。"""
    lines = []
    for line in stmt.split("\n"):
        stripped = line.strip()
        if stripped.startswith("--") or not stripped:
            continue
        lines.append(line)
    return "\n".join(lines)


def convert_passthrough(stmt: str) -> str:
    """INSERT 以外の文を T-SQL に変換する。

    未知の構文はここで例外を投げる。黙って落とすくらいなら止まるほうがよい。
    """
    body = strip_comments(stmt).strip()
    head = body.upper()

    if head.startswith("SET SEARCH_PATH"):
        # USE + スキーマ修飾で代替済みなので不要
        return ""

    if head.startswith("SELECT PG_CATALOG.SET_CONFIG"):
        # search_path の設定。上と同じ理由で不要
        return ""

    if head.startswith("ALTER TABLE"):
        # ALTER TABLE t DISABLE|ENABLE TRIGGER x はスキーマ修飾だけ付ければ通る
        # PostgreSQL 側は予約語のテーブルを "order" のようにクォートしているので、
        # 引用符付きの識別子も受け付ける。
        m = re.match(
            r'ALTER\s+TABLE\s+("?)(?P<t>[A-Za-z_][A-Za-z0-9_]*)\1\s+'
            r"(?P<rest>(DISABLE|ENABLE)\s+TRIGGER\s+.+)",
            body,
            re.IGNORECASE | re.DOTALL,
        )
        if not m:
            raise SystemExit(f"変換規則の無い ALTER TABLE 文です:\n{body}")
        return f"ALTER TABLE zakka_mall.{quote_ident(m.group('t'))} {m.group('rest').strip()};"

    if head.startswith("UPDATE"):
        m = re.match(
            r"UPDATE\s+(\"?)(?P<t>[A-Za-z_][A-Za-z0-9_]*)\1(?P<rest>\s.*)",
            body,
            re.IGNORECASE | re.DOTALL,
        )
        if not m:
            raise SystemExit(f"変換規則の無い UPDATE 文です:\n{body}")
        rest = convert_expressions(to_tsql_literals(m.group("rest")))
        return f"UPDATE zakka_mall.{quote_ident(m.group('t'))}{rest};"

    raise SystemExit(f"変換規則の無い文です（黙って捨てないため停止します）:\n{body[:300]}")


# PostgreSQL の ::型 キャストを T-SQL の CAST(... AS 型) に置き換えるための対応表
CAST_TYPES = {
    "timestamptz": "DATETIMEOFFSET",
    "timestamp": "DATETIME2",
    "date": "DATE",
    "text": "NVARCHAR(MAX)",
    "numeric": "DECIMAL(18, 6)",
    "int": "INT",
    "integer": "INT",
    "bigint": "BIGINT",
}


# PostgreSQL の INTERVAL 単位を T-SQL の DATEADD 単位に対応させる
INTERVAL_UNITS = {
    "year": "year", "years": "year",
    "month": "month", "months": "month",
    "week": "week", "weeks": "week",
    "day": "day", "days": "day",
    "hour": "hour", "hours": "hour",
    "minute": "minute", "minutes": "minute",
    "second": "second", "seconds": "second",
}


def convert_now_literals(text: str) -> str:
    """CURRENT_DATE / CURRENT_TIMESTAMP / NOW() を T-SQL の相当式に置き換える。

    文字列リテラルの中は書き換えない（この関数は to_tsql_literals の後に
    呼ばれる前提で、リテラルは既に N'...' で保護されている）。
    """
    def outside_strings(s: str, fn) -> str:
        out = []
        i = 0
        while i < len(s):
            if s[i] == "'":
                j = i + 1
                while j < len(s):
                    if s[j] == "'":
                        if j + 1 < len(s) and s[j + 1] == "'":
                            j += 2
                            continue
                        break
                    j += 1
                out.append(s[i : j + 1])
                i = j + 1
            else:
                j = i
                while j < len(s) and s[j] != "'":
                    j += 1
                out.append(fn(s[i:j]))
                i = j
        return "".join(out)

    def repl(seg: str) -> str:
        seg = re.sub(r"\bCURRENT_TIMESTAMP\b", "SYSDATETIMEOFFSET()", seg, flags=re.IGNORECASE)
        seg = re.sub(r"\bNOW\s*\(\s*\)", "SYSDATETIMEOFFSET()", seg, flags=re.IGNORECASE)
        seg = re.sub(r"\bCURRENT_DATE\b", "CAST(SYSDATETIME() AS DATE)", seg, flags=re.IGNORECASE)
        return seg

    return outside_strings(text, repl)


def convert_intervals(text: str) -> str:
    """`式 ± INTERVAL '<n> <unit>'` を DATEADD(unit, ±n, 式) に置き換える。

    '2 hours 30 minutes' のような複合単位は DATEADD を入れ子にして表現する。
    未知の単位に出会ったら停止する。
    """
    # 左辺は「括弧で囲まれた式」「関数呼び出し」「識別子」のいずれかを想定する
    pattern = re.compile(
        r"(?P<lhs>CAST\s*\([^()]*(?:\([^()]*\)[^()]*)*\)|SYSDATETIMEOFFSET\s*\(\s*\)|[A-Za-z_][A-Za-z0-9_.]*)"
        r"\s*(?P<sign>[-+])\s*INTERVAL\s*N?'(?P<spec>[^']*)'",
        re.IGNORECASE,
    )

    def repl(m: re.Match) -> str:
        lhs, sign, spec = m.group("lhs"), m.group("sign"), m.group("spec")
        parts = re.findall(r"(\d+)\s+([A-Za-z]+)", spec)
        if not parts or "".join(f"{n} {u}" for n, u in parts).replace(" ", "") != spec.replace(" ", ""):
            raise SystemExit(f"解釈できない INTERVAL です: INTERVAL '{spec}'")
        expr = lhs
        for n, unit in parts:
            tsql_unit = INTERVAL_UNITS.get(unit.lower())
            if tsql_unit is None:
                raise SystemExit(f"未知の INTERVAL 単位です: {unit}")
            amount = f"-{n}" if sign == "-" else n
            expr = f"DATEADD({tsql_unit}, {amount}, {expr})"
        return expr

    prev = None
    while prev != text:
        prev = text
        text = pattern.sub(repl, text)
    if re.search(r"\bINTERVAL\s*N?'", text, re.IGNORECASE):
        raise SystemExit(f"変換できない INTERVAL が残っています:\n{text[:300]}")
    return text


def convert_date_arithmetic(text: str) -> str:
    """`<日付式> ± <整数>` を DATEADD(day, ±n, <日付式>) に置き換える。

    PostgreSQL は date 型に整数を足すと日数加算になるが、
    T-SQL では date に整数を直接足せない（演算子エラーになる）。

    対象は左辺が CAST(... AS DATE) または DATEADD(...) の場合に限る。
    金額同士の足し算などを巻き込まないため、意図的に狭く取っている。
    """
    pattern = re.compile(r"([-+])\s*(\d+)(?![\d.])")
    pos = 0
    while True:
        m = pattern.search(text, pos)
        if m is None:
            return text
        try:
            start_idx = expr_start(text, m.start())
        except SystemExit:
            pos = m.end()
            continue
        lhs = text[start_idx : m.start()].rstrip()
        head = lhs.upper()
        if not (head.startswith("CAST(") and head.rstrip().endswith(")")
                and " AS DATE)" in head) and not head.startswith("DATEADD("):
            pos = m.end()
            continue
        sign, n = m.group(1), m.group(2)
        amount = f"-{n}" if sign == "-" else n
        replacement = f"DATEADD(day, {amount}, {lhs})"
        text = text[:start_idx] + replacement + text[m.end():]
        pos = start_idx + len(replacement)


def convert_time_addition(text: str) -> str:
    """`<日付式> + TIME 'HH:MM:SS'` を T-SQL に置き換える。

    PostgreSQL は date に time を足して timestamp を作れるが、T-SQL にこの演算は無い。
    日付を DATETIME2 に広げてから、時刻を秒数に直して DATEADD する。
    """
    pattern = re.compile(r"([-+])\s*TIME\s*N?'(\d{2}):(\d{2}):(\d{2})'", re.IGNORECASE)
    pos = 0
    while True:
        m = pattern.search(text, pos)
        if m is None:
            return text
        start_idx = expr_start(text, m.start())
        lhs = text[start_idx : m.start()].rstrip()
        sign = -1 if m.group(1) == "-" else 1
        seconds = sign * (int(m.group(2)) * 3600 + int(m.group(3)) * 60 + int(m.group(4)))
        replacement = f"DATEADD(second, {seconds}, CAST({lhs} AS DATETIME2))"
        text = text[:start_idx] + replacement + text[m.end():]
        pos = start_idx + len(replacement)


def convert_expressions(text: str) -> str:
    """PostgreSQL 固有の式を T-SQL に変換する一連の処理をまとめて適用する。

    順序に意味がある。CURRENT_DATE を CAST(...) に直してから INTERVAL を
    DATEADD にし、最後に日付への整数加算を DATEADD にする。
    """
    text = convert_now_literals(text)
    text = convert_casts(text)
    text = convert_intervals(text)
    # 日数加算を先に処理する。`date + 5 + TIME '16:20:00'` のような並びで
    # 時刻加算を先に処理すると、左辺として整数の 5 だけを掴んでしまう。
    text = convert_date_arithmetic(text)
    text = convert_time_addition(text)
    return text


def expr_start(text: str, end: int) -> int:
    """text[:end] の末尾にある「1 つの式」の開始位置を返す。

    括弧の入れ子と文字列リテラルを正しく数える。
    末尾が ')' なら対応する '(' まで戻り、その直前に識別子があれば
    関数呼び出しとみなしてそこまで含める。
    """
    j = end
    while j > 0 and text[j - 1].isspace():
        j -= 1

    if j > 0 and text[j - 1] == ")":
        depth = 0
        k = j - 1
        in_string = False
        while k >= 0:
            ch = text[k]
            if in_string:
                if ch == "'":
                    in_string = False
            elif ch == "'":
                in_string = True
            elif ch == ")":
                depth += 1
            elif ch == "(":
                depth -= 1
                if depth == 0:
                    break
            k -= 1
        if k < 0:
            raise SystemExit(f"式の括弧が閉じていません:\n{text[:300]}")
        start_idx = k
        while start_idx > 0 and (text[start_idx - 1].isalnum() or text[start_idx - 1] in "_."):
            start_idx -= 1
        return start_idx

    if j > 0 and text[j - 1] == "'":
        k = j - 2
        while k >= 0:
            if text[k] == "'":
                if k > 0 and text[k - 1] == "'":
                    k -= 2
                    continue
                break
            k -= 1
        if k < 0:
            raise SystemExit(f"式の引用符が閉じていません:\n{text[:300]}")
        start_idx = k
        if start_idx > 0 and text[start_idx - 1] in ("N", "n"):
            start_idx -= 1
        return start_idx

    k = j
    while k > 0 and (text[k - 1].isalnum() or text[k - 1] in "_."):
        k -= 1
    if k == j:
        raise SystemExit(f"式を解釈できません:\n{text[max(0, end - 80):end + 20]}")
    return k


def convert_casts(text: str) -> str:
    """`式::型` を CAST(式 AS 型) に書き換える。

    左辺は括弧が入れ子になりうる（例: (CAST(SYSDATETIME() AS DATE) - ...)::date）ため、
    正規表現ではなく `::` の直前から括弧の対応を数えて式の開始位置を求める。
    未知のキャスト型に出会ったら停止する。
    """
    type_re = re.compile(r"::([A-Za-z_][A-Za-z0-9_]*)")

    while True:
        m = type_re.search(text)
        if m is None:
            break
        pgtype = m.group(1)
        tsql = CAST_TYPES.get(pgtype.lower())
        if tsql is None and pgtype.lower().endswith("_enum"):
            # PostgreSQL の ENUM 型は T-SQL 側では NVARCHAR + CHECK 制約に置き換えている
            # （01_ddl.sql を参照）。よって ENUM へのキャストは NVARCHAR キャストでよい。
            tsql = "NVARCHAR(30)"
        if tsql is None:
            raise SystemExit(f"未知のキャスト型です: ::{pgtype}")

        i = m.start()
        start_idx = expr_start(text, i)
        j = i
        while j > 0 and text[j - 1].isspace():
            j -= 1
        expr = text[start_idx:j]

        if tsql == "DATETIMEOFFSET":
            # PostgreSQL は '...+00' のような時分を省いたタイムゾーン表記を受け付けるが、
            # SQL Server の DATETIMEOFFSET は '+00:00' 形式でないと変換エラーになる。
            expr = re.sub(r"([+-]\d{2})(')$", r"\1:00\2", expr)

        text = text[:start_idx] + f"CAST({expr} AS {tsql})" + text[m.end():]

    return text


def render_insert(table: str, cols: list[str], rows: list[str]) -> list[str]:
    """INSERT 文を IDENTITY_INSERT 付きの T-SQL として組み立てる。"""
    pk = PRIMARY_KEYS.get(table)
    if pk is None:
        raise SystemExit(f"未知のテーブル: {table}（PRIMARY_KEYS に追加してください）")

    has_pk = any(c.lower() == pk.lower() for c in cols)
    col_list = [quote_ident(c) for c in cols]
    if not has_pk:
        col_list = [quote_ident(pk)] + col_list

    target = f"zakka_mall.{quote_ident(table)}"
    out = [f"-- {table}: {len(rows)} 行", f"SET IDENTITY_INSERT {target} ON;", "GO"]

    for start in range(0, len(rows), MAX_ROWS_PER_INSERT):
        batch = rows[start : start + MAX_ROWS_PER_INSERT]
        if not has_pk:
            # 既存データがあれば、その最大値の続きから採番する。
            # DECLARE はバッチ（GO）をまたげないため、INSERT と同じバッチに置く。
            out.append(
                f"DECLARE @base_{table} BIGINT = "
                f"(SELECT ISNULL(MAX({quote_ident(pk)}), 0) FROM {target});"
            )
        out.append(f"INSERT INTO {target} ({', '.join(col_list)}) VALUES")
        rendered = []
        for offset, row in enumerate(batch):
            inner = convert_expressions(to_tsql_literals(row[1:-1].strip()))
            if has_pk:
                rendered.append(f"({inner})")
            else:
                rendered.append(f"(@base_{table} + {start + offset + 1}, {inner})")
        out.append(",\n".join(rendered) + ";")
        out.append("GO")

    out += [f"SET IDENTITY_INSERT {target} OFF;", "GO", ""]
    return out


def convert(text: str, database: str) -> str:
    header_comment = ""
    m = re.match(r"\s*/\*.*?\*/", text, re.DOTALL)
    if m:
        header_comment = m.group(0).rstrip()
        text = text[m.end():]

    chunks: list[str] = [
        "-- このファイルは tools/pg_to_tsql_data.py が",
        "-- PostgreSQL 版 init-scripts の同名ファイルから自動生成したものです。",
        "-- 手で編集せず、元ファイルを直してから再生成してください。",
        "",
        header_comment,
        "",
        f"USE {database};",
        "GO",
        "",
    ]

    insert_count = 0
    for stmt in split_statements(text):
        body = strip_comments(stmt).strip()
        if not body:
            continue

        m = INSERT_RE.match(body)
        if m:
            insert_count += 1
            table = m.group("table")
            cols = [c.strip() for c in m.group("cols").split(",") if c.strip()]
            rows = split_top_level_tuples(body[m.end():])
            chunks += render_insert(table, cols, rows)
            continue

        converted = convert_passthrough(stmt)
        if converted:
            chunks += [converted, "GO", ""]

    if insert_count == 0:
        raise SystemExit("INSERT 文が 1 件も見つかりませんでした")

    return "\n".join(chunks) + "\n"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("src", type=pathlib.Path)
    ap.add_argument("dst", type=pathlib.Path)
    ap.add_argument("--database", default="dbt_demo")
    args = ap.parse_args()

    converted = convert(args.src.read_text(encoding="utf-8"), args.database)
    args.dst.write_text(converted, encoding="utf-8")
    print(f"{args.src} -> {args.dst} ({len(converted.splitlines())} 行)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
