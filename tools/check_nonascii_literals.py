#!/usr/bin/env python3
"""N 接頭辞の無い非 ASCII 文字列リテラルを検出する。

SQL Server では、N を付けない文字列リテラルは VARCHAR（データベースの既定コードページ）
として解釈される。そのコードページで表現できない文字は **黙って '?' に置き換えられる**。

日本語は照合順序が日本語であれば通ることが多いため見逃しやすいが、
絵文字のような BMP 外の文字は確実に壊れる。実際、chapter5 の quality_dashboard で
'🟡 Minor Issues' が '?? Minor Issues' になっていた（0x3F3F = '??'）。

エラーにならず値だけが壊れるため、机上のレビューでは気づけない。
このスクリプトで機械的に洗い出す。

使い方:
    python3 tools/check_nonascii_literals.py <ファイル|ディレクトリ> [...]
"""

from __future__ import annotations

import argparse
import pathlib
import sys


def find_literals(text: str):
    """(開始位置, リテラル本体, N 接頭辞の有無) を列挙する。"""
    i = 0
    while i < len(text):
        if text[i] == "'":
            has_n = i > 0 and text[i - 1] in ("N", "n") and (
                i < 2 or not (text[i - 2].isalnum() or text[i - 2] == "_")
            )
            j = i + 1
            while j < len(text):
                if text[j] == "'":
                    if j + 1 < len(text) and text[j + 1] == "'":
                        j += 2
                        continue
                    break
                j += 1
            yield i, text[i + 1 : j], has_n
            i = j + 1
        else:
            i += 1


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("targets", nargs="+")
    args = ap.parse_args()

    findings = 0
    for t in args.targets:
        p = pathlib.Path(t)
        files = sorted(p.rglob("*.sql")) + sorted(p.rglob("*.yml")) if p.is_dir() else [p]
        for f in files:
            # 生成物やパッケージは対象外
            if any(part in ("target", "dbt_packages", "logs", ".venv", "dbt_internal_packages")
                   for part in f.parts):
                continue
            try:
                text = f.read_text(encoding="utf-8")
            except (UnicodeDecodeError, OSError):
                continue
            for line_no, line in enumerate(text.split("\n"), 1):
                stripped = line.lstrip()
                if stripped.startswith("--") or stripped.startswith("#"):
                    continue
                for _, body, has_n in find_literals(line):
                    if has_n:
                        continue
                    if any(ord(ch) > 127 for ch in body):
                        findings += 1
                        print(f"{f}:{line_no}: N 接頭辞なし: '{body[:60]}'")

    if findings:
        print(f"\n=== {findings} 件検出。SQL Server では '?' に化ける可能性がある ===")
        return 1
    print("=== N 接頭辞の無い非 ASCII リテラルは見つからなかった ===")
    return 0


if __name__ == "__main__":
    sys.exit(main())
