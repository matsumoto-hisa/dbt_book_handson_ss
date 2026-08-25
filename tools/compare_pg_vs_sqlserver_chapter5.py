#!/usr/bin/env python3
"""chapter5 の PostgreSQL 版と SQL Server 版の dbt 実行結果を突き合わせる検証スクリプト。

「dbt build が通った」ことは移植が正しいことを意味しない。
行数が合っていても日本語が '?' に化けていたり、曜日が 1 日ずれていたりする
（T-SQL の datepart(weekday) は SET DATEFIRST 依存で静かにずれる）。
そこで両方の DB に同じ意味の集計クエリを投げ、値そのものを比較する。

前提:
  * SQL Server:  chapter5/compose.sqlserver.yml を起動し dbt build 済み
  * PostgreSQL:  比較用の参照環境（コンテナ名は --pg-container で指定）を起動し
                 chapter5/dbt_project 側で dbt build 済み

使い方:
    python3 tools/compare_pg_vs_sqlserver_chapter5.py
    python3 tools/compare_pg_vs_sqlserver_chapter5.py --pg-container ch5_pg_oracle
"""
import argparse, subprocess, sys, decimal, re

parser = argparse.ArgumentParser()
parser.add_argument("--pg-container", default="ch5_pg_oracle",
                    help="比較用 PostgreSQL のコンテナ名")
parser.add_argument("--ms-container", default="dbt_zakka_mall_ch5_mssql",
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
    # --- 手で書き換えた計算ロジックを重点的に突き合わせる ---
    # age は age() -> datediff(year, ...) + 誕生日未到来の補正に書き換えた箇所。
    # 補正を 1 つ間違えるだけで全員の年齢が 1 歳ずれるが、既存のテストは通ってしまう。
    ("stg customers: age の全値",
     "select customer_id, age from analytics_staging.stg_zakka_mall__customers order by customer_id",
     "select customer_id, age from analytics_staging.stg_zakka_mall__customers order by customer_id"),
    ("stg customers: age の分布",
     "select age, count(*) from analytics_staging.stg_zakka_mall__customers group by age order by age",
     "select age, count(*) from analytics_staging.stg_zakka_mall__customers group by age order by age"),

    # profit_margin は ::numeric(10,2) -> cast(... as decimal(10,2)) に書き換えた箇所。
    # T-SQL は除算結果の位取りを独自の規則で決めるため、丸め位置がずれる可能性がある。
    ("stg products: profit_margin の全値",
     "select product_id, profit_margin from analytics_staging.stg_zakka_mall__products order by product_id",
     "select product_id, profit_margin from analytics_staging.stg_zakka_mall__products order by product_id"),

    # --- marts の金額系（decimal(15,2) キャストを書き換えた箇所） ---
    ("dim_customers: 件数と金額合計",
     "select count(*), sum(total_amount), sum(avg_order_amount), sum(customer_lifetime_value), sum(total_orders) from analytics_marts.dim_customers",
     "select count(*), sum(total_amount), sum(avg_order_amount), sum(customer_lifetime_value), sum(total_orders) from analytics_marts.dim_customers"),
    ("dim_customers: LTV の全値",
     "select customer_id, total_amount, avg_order_amount, customer_lifetime_value from analytics_marts.dim_customers order by customer_id",
     "select customer_id, total_amount, avg_order_amount, customer_lifetime_value from analytics_marts.dim_customers order by customer_id"),
    ("dim_products: 売上・利益の全値",
     "select product_id, total_revenue, total_profit, total_sold_quantity, total_orders from analytics_marts.dim_products order by product_id",
     "select product_id, total_revenue, total_profit, total_sold_quantity, total_orders from analytics_marts.dim_products order by product_id"),

    # --- fct_orders: array_agg -> row_number() に書き換えた最新支払い方法 ---
    # 同一 order_id 内で payment_date が同値だと、どの行を 1 位とみなすかで結果が割れうる。
    ("fct_orders: payment_method の全値",
     "select order_id, payment_status, payment_method, payment_date from analytics_marts.fct_orders order by order_id",
     "select order_id, payment_status, payment_method, payment_date from analytics_marts.fct_orders order by order_id"),
    ("payment_date が同値で並ぶ注文の有無（同値があると順序依存になる）",
     "select count(*) from (select order_id, payment_date from zakka_mall.payment group by order_id, payment_date having count(*) > 1) t",
     "select count(*) from (select order_id, payment_date from zakka_mall.payment group by order_id, payment_date having count(*) > 1) t"),
    ("fct_orders: 集計",
     "select count(*), sum(total_amount), sum(item_count), sum(total_quantity) from analytics_marts.fct_orders",
     "select count(*), sum(total_amount), sum(item_count), sum(total_quantity) from analytics_marts.fct_orders"),

    # --- quality レイヤー ---
    ("quality_assessment: 次元別の判定",
     "select quality_dimension, quality_status, count(*) from analytics_quality.quality_assessment group by quality_dimension, quality_status order by quality_dimension, quality_status",
     "select quality_dimension, quality_status, count(*) from analytics_quality.quality_assessment group by quality_dimension, quality_status order by quality_dimension, quality_status"),
    ("quality_assessment: スコアの全値",
     "select table_name, column_name, quality_dimension, total_records, quality_records, quality_score, quality_status from analytics_quality.quality_assessment order by table_name, column_name, quality_dimension",
     "select table_name, column_name, quality_dimension, total_records, quality_records, quality_score, quality_status from analytics_quality.quality_assessment order by table_name, column_name, quality_dimension"),
    # dashboard_refresh_time はビルド時刻なので比較対象から外す。
    # status_indicator には絵文字（BMP 外）が入る。N 接頭辞を付け忘れると
    # 黙って '?' に化けるため、ここで必ず突き合わせる。
    ("quality_dashboard: 全値（実行時刻を除く）",
     "select table_name, quality_grade, status_indicator, overall_quality_score, pass_rate,"
     " total_assessments, passed_assessments, failed_assessments, excellent_dimensions,"
     " good_dimensions, poor_dimensions, total_dimensions, business_impact, data_contamination,"
     " action_priority, execution_priority, min_quality_score, max_quality_score"
     " from analytics_quality.quality_dashboard order by table_name, execution_priority",
     "select table_name, quality_grade, status_indicator, overall_quality_score, pass_rate,"
     " total_assessments, passed_assessments, failed_assessments, excellent_dimensions,"
     " good_dimensions, poor_dimensions, total_dimensions, business_impact, data_contamination,"
     " action_priority, execution_priority, min_quality_score, max_quality_score"
     " from analytics_quality.quality_dashboard order by table_name, execution_priority"),
    ("business_impact_matrix: 優先度",
     "select data_asset, action_priority, execution_priority from analytics_quality.business_impact_matrix order by data_asset",
     "select data_asset, action_priority, execution_priority from analytics_quality.business_impact_matrix order by data_asset"),

    # --- 失敗するテストが「同じ 16 行」を指しているかの確認 ---
    ("利益率テストが検出する商品 ID",
     "select product_id from analytics_staging.stg_zakka_mall__products where cost is not null and price > 0 and abs(profit_margin - round((price - cost)::decimal / price::decimal, 3)) > 0.001 order by product_id",
     "select product_id from analytics_staging.stg_zakka_mall__products where cost is not null and price > 0 and abs(profit_margin - round(cast(price - cost as decimal(18,6)) / cast(price as decimal(18,6)), 3)) > 0.001 order by product_id"),

    # --- 日本語 ---
    ("日本語: 商品名サンプル",
     "select product_name from analytics_marts.dim_products order by product_id limit 5",
     "select top 5 product_name from analytics_marts.dim_products order by product_id"),
    ("日本語: 顧客名サンプル",
     "select customer_name from analytics_marts.dim_customers order by customer_id limit 5",
     "select top 5 customer_name from analytics_marts.dim_customers order by customer_id"),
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
