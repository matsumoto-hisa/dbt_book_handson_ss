#!/usr/bin/env python3
"""chapter4 の PostgreSQL 版と SQL Server 版の dbt 実行結果を突き合わせる検証スクリプト。

「dbt build が通った」ことは移植が正しいことを意味しない。
行数が合っていても日本語が '?' に化けていたり、曜日が 1 日ずれていたりする
（T-SQL の datepart(weekday) は SET DATEFIRST 依存で静かにずれる）。
そこで両方の DB に同じ意味の集計クエリを投げ、値そのものを比較する。

前提:
  * SQL Server:  chapter4/compose.sqlserver.yml を起動し dbt build 済み
  * PostgreSQL:  比較用の参照環境（コンテナ名は --pg-container で指定）を起動し
                 chapter4/dbt_project 側で dbt build 済み

使い方:
    python3 tools/compare_pg_vs_sqlserver.py
    python3 tools/compare_pg_vs_sqlserver.py --pg-container ch4_pg_oracle
"""
import argparse, subprocess, sys, decimal, re

parser = argparse.ArgumentParser()
parser.add_argument("--pg-container", default="ch4_pg_oracle",
                    help="比較用 PostgreSQL のコンテナ名")
parser.add_argument("--ms-container", default="dbt_zakka_mall_mssql",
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
    # (名前, PostgreSQL用SQL, SQLServer用SQL)
    ("dim_dates 件数/範囲",
     "select count(*), min(date_day), max(date_day) from analytics_marts_core.dim_dates",
     "select count(*), min(date_day), max(date_day) from analytics_marts_core.dim_dates"),
    ("dim_dates 曜日分布",
     "select day_of_week, day_name, count(*) from analytics_marts_core.dim_dates group by day_of_week, day_name order by day_of_week",
     "select day_of_week, day_name, count(*) from analytics_marts_core.dim_dates group by day_of_week, day_name order by day_of_week"),
    ("dim_dates 月末フラグ",
     "select count(*) from analytics_marts_core.dim_dates where is_month_end",
     "select count(*) from analytics_marts_core.dim_dates where is_month_end = 1"),
    ("dim_customers 件数",
     "select count(*) from analytics_marts_core.dim_customers",
     "select count(*) from analytics_marts_core.dim_customers"),
    ("dim_customers 地域分布",
     "select region, count(*) from analytics_marts_core.dim_customers group by region order by region",
     "select region, count(*) from analytics_marts_core.dim_customers group by region order by region"),
    ("dim_products 件数/価格帯",
     "select price_tier, count(*), sum(unit_price) from analytics_marts_core.dim_products group by price_tier order by price_tier",
     "select price_tier, count(*), sum(unit_price) from analytics_marts_core.dim_products group by price_tier order by price_tier"),
    ("fct_orders 集計",
     "select count(*), sum(total_amount), sum(item_count), min(order_date), max(order_date) from analytics_marts_core.fct_orders",
     "select count(*), sum(total_amount), sum(item_count), min(order_date), max(order_date) from analytics_marts_core.fct_orders"),
    ("fct_orders fulfillment分布",
     "select fulfillment_status, count(*) from analytics_marts_core.fct_orders group by fulfillment_status order by fulfillment_status",
     "select fulfillment_status, count(*) from analytics_marts_core.fct_orders group by fulfillment_status order by fulfillment_status"),
    ("fct_order_items 集計",
     "select count(*), sum(quantity), sum(line_total) from analytics_marts_core.fct_order_items",
     "select count(*), sum(quantity), sum(line_total) from analytics_marts_core.fct_order_items"),
    ("sales_summary 集計",
     "select count(*), sum(order_count), sum(total_sales), round(sum(sales_7day_avg)::numeric,2) from analytics_marts_sales.sales_summary",
     "select count(*), sum(order_count), sum(total_sales), round(cast(sum(sales_7day_avg) as decimal(38,6)),2) from analytics_marts_sales.sales_summary"),
    ("sales_obt 集計",
     "select count(*), sum(line_total), sum(price_change_percent) from analytics_marts_sales.sales_obt",
     "select count(*), sum(line_total), sum(price_change_percent) from analytics_marts_sales.sales_obt"),
    ("sales_obt 曜日名分布",
     "select order_day_name, count(*) from analytics_marts_sales.sales_obt group by order_day_name order by order_day_name",
     "select order_day_name, count(*) from analytics_marts_sales.sales_obt group by order_day_name order by order_day_name"),
    ("customer_analysis RFMセグメント",
     "select customer_segment, count(*), sum(total_spent) from analytics_marts_marketing.customer_analysis group by customer_segment order by customer_segment",
     "select customer_segment, count(*), sum(total_spent) from analytics_marts_marketing.customer_analysis group by customer_segment order by customer_segment"),
    ("customer_analysis 経過日数",
     "select min(days_since_last_order), max(days_since_last_order), sum(days_since_last_order) from analytics_marts_marketing.customer_analysis",
     "select min(days_since_last_order), max(days_since_last_order), sum(days_since_last_order) from analytics_marts_marketing.customer_analysis"),
    ("product_performance ライフサイクル",
     "select product_lifecycle_stage, count(*), sum(total_sales) from analytics_marts_sales.product_performance group by product_lifecycle_stage order by product_lifecycle_stage",
     "select product_lifecycle_stage, count(*), sum(total_sales) from analytics_marts_sales.product_performance group by product_lifecycle_stage order by product_lifecycle_stage"),
    ("product_performance ABC分析",
     "select abc_category, count(*) from analytics_marts_sales.product_performance group by abc_category order by abc_category",
     "select abc_category, count(*) from analytics_marts_sales.product_performance group by abc_category order by abc_category"),
    ("order_processing 配送速度",
     "select delivery_speed_category, count(*) from analytics_marts_operations.order_processing group by delivery_speed_category order by delivery_speed_category",
     "select delivery_speed_category, count(*) from analytics_marts_operations.order_processing group by delivery_speed_category order by delivery_speed_category"),
    ("order_processing 問題フラグ",
     "select count(*) from analytics_marts_operations.order_processing where has_operational_issue",
     "select count(*) from analytics_marts_operations.order_processing where has_operational_issue = 1"),
    ("日本語: 商品名サンプル",
     "select product_name from analytics_marts_core.dim_products order by product_id limit 3",
     "select top 3 product_name from analytics_marts_core.dim_products order by product_id"),
    ("日本語: カテゴリ階層",
     "select category_path from analytics_marts_core.dim_products where category_path is not null order by product_id limit 3",
     "select top 3 category_path from analytics_marts_core.dim_products where category_path is not null order by product_id"),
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
