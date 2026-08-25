#!/usr/bin/env python3
"""appendixA の PostgreSQL 版と SQL Server 版の dbt 実行結果を突き合わせる検証スクリプト。

「dbt build が通った」ことは移植が正しいことを意味しない。
行数が合っていても日本語が '?' に化けていたり、曜日が 1 日ずれていたりする
（T-SQL の datepart(weekday) は SET DATEFIRST 依存で静かにずれる）。
そこで両方の DB に同じ意味の集計クエリを投げ、値そのものを比較する。

前提:
  * SQL Server:  appendixA/compose.sqlserver.yml を起動し dbt build 済み
  * PostgreSQL:  比較用の参照環境（コンテナ名は --pg-container で指定）を起動し
                 appendixA/dbt_project 側で dbt build 済み

使い方:
    python3 tools/compare_pg_vs_sqlserver_appendixa.py
    python3 tools/compare_pg_vs_sqlserver_appendixa.py --pg-container apdx_pg_oracle
"""
import argparse, subprocess, sys, decimal, re

parser = argparse.ArgumentParser()
parser.add_argument("--pg-container", default="apdx_pg_oracle",
                    help="比較用 PostgreSQL のコンテナ名")
parser.add_argument("--ms-container", default="dbt_zakka_mall_apdx_mssql",
                    help="SQL Server のコンテナ名")
args = parser.parse_args()

PG = ["docker", "exec", "-i", args.pg_container, "psql", "-U", "dbt_user", "-d", "dbt_demo",
      "-t", "-A", "-F", "|", "-c"]
MS = ["docker", "exec", "-i", args.ms_container, "/opt/mssql-tools18/bin/sqlcmd",
      "-S", "localhost", "-U", "dbt_user", "-P", "dbtP@ssw0rd!", "-d", "dbt_demo",
      "-C", "-I", "-h", "-1", "-W", "-s", "|", "-Q"]


def run(cmd, sql):
    out = subprocess.run(cmd + [sql], capture_output=True, text=True)
    if out.returncode != 0:
        return f"ERROR: {out.stderr.strip()[:200]}"
    lines = [l.strip() for l in out.stdout.strip().split("\n") if l.strip()]
    lines = [l for l in lines if not l.startswith("---") and "rows affected" not in l]
    return lines


def norm(v):
    v = v.strip()
    if v.upper() in ("NULL", ""):
        return None
    # 日付リテラルの表記ゆれを吸収する。
    # dim_dates.date_day は PostgreSQL 側が timestamp、SQL Server 側が date になる
    # （dbt_utils の既定 date_spine が timestamp を返すのに対し、
    #   本リポジトリの sqlserver__date_spine は date を返すため）。
    # 日付としての値は同一なので、末尾の 00:00:00 を落として比較する。
    v = re.sub(r"^(\d{4}-\d{2}-\d{2})[ T]00:00:00(\.0+)?$", r"\1", v)
    try:
        d = decimal.Decimal(v)
        # 数値は小数第 2 位までで比較（型の内部表現差を吸収）
        return str(d.quantize(decimal.Decimal("0.01")))
    except Exception:
        return v


CHECKS = [
    ("dim_dates 件数/範囲",
     "select count(*), min(date_day), max(date_day) from analytics_dimensional.dim_dates",
     "select count(*), min(date_day), max(date_day) from analytics_dimensional.dim_dates"),
    ("dim_dates 曜日分布",
     "select day_of_week, day_name, count(*) from analytics_dimensional.dim_dates group by day_of_week, day_name order by day_of_week",
     "select day_of_week, day_name, count(*) from analytics_dimensional.dim_dates group by day_of_week, day_name order by day_of_week"),
    ("dim_customers 件数",
     "select count(*) from analytics_dimensional.dim_customers",
     "select count(*) from analytics_dimensional.dim_customers"),
    ("dim_customers 地域分布",
     "select region, count(*) from analytics_dimensional.dim_customers group by region order by region",
     "select region, count(*) from analytics_dimensional.dim_customers group by region order by region"),
    ("dim_customers 継続期間セグメント",
     "select customer_tenure_segment, count(*) from analytics_dimensional.dim_customers group by customer_tenure_segment order by customer_tenure_segment",
     "select customer_tenure_segment, count(*) from analytics_dimensional.dim_customers group by customer_tenure_segment order by customer_tenure_segment"),
    ("dim_products 価格帯",
     "select price_tier, count(*), sum(unit_price) from analytics_dimensional.dim_products group by price_tier order by price_tier",
     "select price_tier, count(*), sum(unit_price) from analytics_dimensional.dim_products group by price_tier order by price_tier"),
    ("fct_orders 集計",
     "select count(*), sum(total_amount), min(order_date), max(order_date) from analytics_dimensional.fct_orders",
     "select count(*), sum(total_amount), min(order_date), max(order_date) from analytics_dimensional.fct_orders"),
    ("fct_order_items 集計",
     "select count(*), sum(quantity), sum(line_total) from analytics_dimensional.fct_order_items",
     "select count(*), sum(quantity), sum(line_total) from analytics_dimensional.fct_order_items"),
    ("日本語: 商品名サンプル",
     "select product_name from analytics_dimensional.dim_products order by product_id limit 3",
     "select top 3 product_name from analytics_dimensional.dim_products order by product_id"),
    ("日本語: 顧客名サンプル",
     "select customer_name from analytics_dimensional.dim_customers order by customer_id limit 3",
     "select top 3 customer_name from analytics_dimensional.dim_customers order by customer_id"),
]

fails = []
for name, pgsql, mssql in CHECKS:
    pg = run(PG, pgsql)
    ms = run(MS, mssql)
    if isinstance(pg, str) or isinstance(ms, str):
        fails.append((name, pg, ms)); print(f"[ERR ] {name}\n   PG={pg}\n   MS={ms}"); continue
    pgn = [[norm(c) for c in l.split("|")] for l in pg]
    msn = [[norm(c) for c in l.split("|")] for l in ms]
    if pgn == msn:
        print(f"[OK  ] {name}  ({len(pgn)} 行)")
    elif sorted(map(str, pgn)) == sorted(map(str, msn)):
        # 行の中身は完全に一致し、並び順だけが違うケース。
        # 日本語を order by すると、PostgreSQL(--locale=C はバイト順)と
        # SQL Server(Japanese_CI_AS は日本語の照合順)で並びが変わるため。
        # 値の正しさには影響しないので一致として扱い、事実だけ書き添える。
        print(f"[OK  ] {name}  ({len(pgn)} 行) ※並び順のみ相違（日本語の照合順序の違い）")
    else:
        fails.append((name, pgn, msn))
        print(f"[DIFF] {name}")
        for a, b in zip(pgn, msn):
            if a != b:
                print(f"        PG: {a}\n        MS: {b}")
        if len(pgn) != len(msn):
            print(f"        行数差 PG={len(pgn)} MS={len(msn)}")

print()
print(f"=== {len(CHECKS) - len(fails)}/{len(CHECKS)} 一致 ===")
sys.exit(1 if fails else 0)
