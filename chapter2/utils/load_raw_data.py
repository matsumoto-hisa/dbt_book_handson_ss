"""第 2 章ハンズオン用 raw データロードスクリプト（SQL Server 版）。

処理の流れ:
    1. Jaffle Shop の raw CSV を jaffle-data/ にダウンロード（既に存在する場合はスキップ）
    2. ローカルの SQL Server に接続
    3. jaffle_shop_ch2_raw スキーマに raw_customers / raw_orders / raw_items を再作成
    4. CSV を読み込んで一括 INSERT

書籍本編（Redshift 版）との違い:
    本編は CloudFormation で建てた S3 バケットへ CSV を上げ、Redshift Data API から
    COPY コマンドで取り込む。SQL Server 版はクラウドを使わないため、
    CSV を直接読んで INSERT する。投入されるデータは本編とまったく同じ。

前提:
    - docker compose up -d で SQL Server が起動していること
    - ホスト側に ODBC ドライバが入っていること
        brew install unixodbc
        HOMEBREW_ACCEPT_EULA=Y brew install microsoft/mssql-release/msodbcsql18

実行方法（chapter2 ディレクトリ直下から）::

    uv run python utils/load_raw_data.py
"""

from __future__ import annotations

import csv
import sys
import urllib.request
from datetime import datetime
from pathlib import Path

import pyodbc

# ---------------------------------------------------------------------------
# 定数
# ---------------------------------------------------------------------------

SCHEMA_NAME = "jaffle_shop_ch2_raw"

CH2_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = CH2_DIR / "jaffle-data"

JAFFLE_BASE_URL = "https://raw.githubusercontent.com/dbt-labs/jaffle-shop/main/seeds/jaffle-data"
CSV_FILES = ("raw_customers.csv", "raw_orders.csv", "raw_items.csv")

# 接続情報。compose.yml の設定と対応している。
CONNECTION = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost,1436;"
    "DATABASE=dbt_demo;"
    "UID=dbt_user;"
    "PWD=dbtP@ssw0rd!;"
    # ローカルコンテナは自己署名証明書のため、Driver 18 の既定（Encrypt=yes）のままだと
    # 証明書検証で必ず失敗する。ローカル限定で信頼する。
    "Encrypt=yes;TrustServerCertificate=yes;"
)

# raw テーブルの定義。
# 文字列はすべて NVARCHAR にしている。N を付けないリテラルや VARCHAR 列は
# データベースの既定コードページで解釈され、表現できない文字が黙って '?' になるため。
TABLE_DDLS: dict[str, str] = {
    "raw_customers": (
        "CREATE TABLE {schema}.raw_customers ("
        "  id   NVARCHAR(36),"
        "  name NVARCHAR(200)"
        ")"
    ),
    "raw_orders": (
        "CREATE TABLE {schema}.raw_orders ("
        "  id          NVARCHAR(36),"
        "  customer    NVARCHAR(36),"
        "  ordered_at  DATETIME2,"
        "  store_id    NVARCHAR(36),"
        "  subtotal    INT,"
        "  tax_paid    INT,"
        "  order_total INT"
        ")"
    ),
    "raw_items": (
        "CREATE TABLE {schema}.raw_items ("
        "  id       NVARCHAR(36),"
        "  order_id NVARCHAR(36),"
        "  sku      NVARCHAR(20)"
        ")"
    ),
}

# CSV の列順（ヘッダーと一致させる）
TABLE_COLUMNS: dict[str, tuple[str, ...]] = {
    "raw_customers": ("id", "name"),
    "raw_orders": ("id", "customer", "ordered_at", "store_id", "subtotal", "tax_paid", "order_total"),
    "raw_items": ("id", "order_id", "sku"),
}

# 整数として投入する列（CSV は全て文字列で読まれるため明示的に変換する）
INT_COLUMNS = {"subtotal", "tax_paid", "order_total"}

# 日時として投入する列。
# CSV は '2024-09-01T15:01:00' という ISO 8601 形式で、日付と時刻の区切りが 'T' になっている。
# この文字列をそのまま DATETIME2 列へ渡すと ODBC ドライバが解釈できず
# 「Invalid character value for cast specification」で失敗するため、
# Python 側で datetime に変換してから渡す。
DATETIME_COLUMNS = {"ordered_at"}

BATCH_SIZE = 1000


def green(text: str) -> str:
    return f"\033[32m{text}\033[0m"


def red(text: str) -> str:
    return f"\033[31m{text}\033[0m"


def print_step(text: str) -> None:
    print(f"\n>>> {text}")


# ---------------------------------------------------------------------------
# 個別ステップ
# ---------------------------------------------------------------------------


def download_csv_files() -> None:
    """Jaffle Shop の raw CSV を jaffle-data/ にダウンロードする。既存はスキップ。"""
    print_step("Jaffle Shop の CSV を準備")
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    for fname in CSV_FILES:
        dest = DATA_DIR / fname
        if dest.exists():
            print(f"  {fname} 既存 (スキップ)")
            continue
        url = f"{JAFFLE_BASE_URL}/{fname}"
        print(f"  {fname} を取得中: {url}")
        with urllib.request.urlopen(url) as resp, dest.open("wb") as f:
            f.write(resp.read())


def connect() -> pyodbc.Connection:
    print_step("SQL Server に接続")
    try:
        conn = pyodbc.connect(CONNECTION, autocommit=False)
    except pyodbc.Error as e:
        print(red("  SQL Server に接続できませんでした。"))
        print(red(f"    {e}"))
        print("  確認事項:")
        print("    - docker compose ps で sqlserver が healthy になっているか")
        print("    - docker compose logs mssql-init で初期化が完了しているか")
        print("    - ODBC Driver 18 for SQL Server がホストに入っているか")
        raise SystemExit(1)
    print(green("  接続しました"))
    return conn


def load_table(conn: pyodbc.Connection, table: str) -> int:
    """CSV を読み込んでテーブルを再作成し、行を投入する。"""
    columns = TABLE_COLUMNS[table]
    csv_path = DATA_DIR / f"{table}.csv"

    cur = conn.cursor()
    cur.execute(f"DROP TABLE IF EXISTS {SCHEMA_NAME}.{table}")
    cur.execute(TABLE_DDLS[table].format(schema=SCHEMA_NAME))

    placeholders = ", ".join("?" for _ in columns)
    insert_sql = (
        f"INSERT INTO {SCHEMA_NAME}.{table} ({', '.join(columns)}) VALUES ({placeholders})"
    )
    # 1 行ずつ往復すると数万行で極端に遅くなるためまとめて送る
    cur.fast_executemany = True

    total = 0
    with csv_path.open(newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        missing = set(columns) - set(reader.fieldnames or [])
        if missing:
            raise SystemExit(red(f"  {csv_path.name} に列が見つかりません: {sorted(missing)}"))

        batch: list[tuple] = []
        for row in reader:
            values = []
            for col in columns:
                raw = row[col]
                if raw == "":
                    values.append(None)
                elif col in INT_COLUMNS:
                    values.append(int(raw))
                elif col in DATETIME_COLUMNS:
                    values.append(datetime.fromisoformat(raw))
                else:
                    values.append(raw)
            batch.append(tuple(values))
            if len(batch) >= BATCH_SIZE:
                cur.executemany(insert_sql, batch)
                total += len(batch)
                batch.clear()
        if batch:
            cur.executemany(insert_sql, batch)
            total += len(batch)

    conn.commit()
    return total


# ---------------------------------------------------------------------------
# エントリポイント
# ---------------------------------------------------------------------------


def main() -> int:
    print("=" * 52)
    print("第 2 章 raw データロード（SQL Server）")
    print("  接続先: localhost,1436 / dbt_demo")
    print(f"  スキーマ: {SCHEMA_NAME}")
    print("=" * 52)

    download_csv_files()

    conn = connect()
    try:
        print_step("raw テーブルを再作成して投入")
        for table in TABLE_DDLS:
            count = load_table(conn, table)
            print(green(f"  {SCHEMA_NAME}.{table} に {count} 行投入しました"))
    finally:
        conn.close()

    print()
    print("=" * 52)
    print(green("raw データのロードが完了しました。"))
    for table in TABLE_DDLS:
        print(f"  {SCHEMA_NAME}.{table}")
    print("=" * 52)
    return 0


if __name__ == "__main__":
    sys.exit(main())
