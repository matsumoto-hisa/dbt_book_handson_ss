# 第5章 データ品質管理 — SQL Server 版ハンズオン環境

書籍本編の chapter5 は PostgreSQL を前提にしています。本ドキュメントは、**同じ内容を
SQL Server（Microsoft SQL Server 2022）で、Mac 上のローカル環境だけで**実施するための
追加手順です。

PostgreSQL 版のファイルには一切手を入れていません。両方を同時に起動して比較できます。

| | PostgreSQL 版（書籍本編） | SQL Server 版（本ドキュメント） |
|---|---|---|
| Compose | `compose.yml` | `compose.sqlserver.yml` |
| 初期化 SQL | `init-scripts/` | `init-scripts-sqlserver/` |
| dbt プロジェクト | `dbt_project/` | `dbt_project_sqlserver/` |
| DB ポート | 5432 | 1434 |

> chapter4（1433）・appendixA（1435）と同時に起動できるようポートをずらしています。
> ただし SQL Server は 1 インスタンスあたり 2GB 程度のメモリを要求します。
> 複数章を同時に起動すると `リソース プール 'default' でクエリ実行のためのメモリ
> リソースを待機中にタイムアウトが発生しました` で失敗するので、使わない章は
> `docker compose -f compose.sqlserver.yml stop` で止めてください。

## 前提条件

chapter4 と同じです。**Docker Desktop の Rosetta 有効化**と **ODBC ドライバのインストール**が
必要です。[chapter4/README.sqlserver.md の「前提条件」](../chapter4/README.sqlserver.md#前提条件)を
参照してください。

## 環境構築

### 1. SQL Server の起動

```bash
cd chapter5

docker compose -f compose.sqlserver.yml up -d

# 起動確認（sqlserver が healthy、mssql-init が exited(0) になれば完了）
docker compose -f compose.sqlserver.yml ps
docker compose -f compose.sqlserver.yml logs mssql-init
```

```
init-scripts-sqlserver/
├── 00_database.sql             # データベースと dbt 用ログインの作成
├── 01_ddl.sql                  # テーブル定義（DDL）
├── 02_master_data.sql          # マスタデータ
├── 03_transaction_data.sql     # トランザクションデータ
├── 04_quality_issues_data.sql  # データ品質問題を含むデータ
└── 05_dbt_schemas.sql          # dbt が書き込むスキーマの事前作成
```

`02`〜`04` は PostgreSQL 版から `tools/pg_to_tsql_data.py` で自動生成しています。
手で編集せず、元ファイルを直してから再生成してください。

```bash
# リポジトリルートで実行
for f in 02_master_data 03_transaction_data 04_quality_issues_data; do
  python3 tools/pg_to_tsql_data.py chapter5/init-scripts/$f.sql chapter5/init-scripts-sqlserver/$f.sql
done
```

### 2. dbt プロジェクトのセットアップと実行

```bash
cd chapter5/dbt_project_sqlserver

uv sync
export DBT_PROFILES_DIR=$PWD   # PowerShell では $env:DBT_PROFILES_DIR = $PWD

uv run dbt debug
uv run dbt deps
uv run dbt build
```

`Done. PASS=168 WARN=27 ERROR=2` になれば成功です。

**ERROR=2 は失敗ではありません。** 本章は「データ品質問題をテストで検出する」ことが
主題であり、この 2 件は意図的に仕込まれた品質問題をテストが正しく検出した結果です。
PostgreSQL 版でもまったく同じ 2 件が検出されます（後述の「PostgreSQL 版との一致を確認する」参照）。

| 検出されたテスト | 内容 |
|---|---|
| `business_rule_product_profit_margin_calculation` | 利益率の計算が定義とずれている商品 16 件（PostgreSQL 版と同数） |
| `test_unique_combination_stg_zakka_mall__products_product_name__category_id` | 商品名の重複（PostgreSQL 版 1 件 / SQL Server 版 2 件。差の理由は後述） |

## PostgreSQL 版との一致を確認する

```bash
# 比較用の PostgreSQL を 5434 番で起動
docker run -d --name ch5_pg_oracle \
  -e POSTGRES_DB=dbt_demo -e POSTGRES_USER=dbt_user -e POSTGRES_PASSWORD=dbt_password \
  -e POSTGRES_INITDB_ARGS="--encoding=UTF-8 --locale=C" -p 5434:5432 \
  -v "$PWD/chapter5/init-scripts:/docker-entrypoint-initdb.d:ro" postgres:17.5

# profiles.yml の port を 5434 にしたもので chapter5/dbt_project 側を dbt build
```

PostgreSQL 版の結果は `PASS=245 WARN=32 ERROR=2` で、**失敗するテストは SQL Server 版と同じ 2 件**です
（PASS 数の差は、SQL Server 版で `dbt_project_evaluator` を導入していないぶんモデル・テストが少ないためです）。

さらに、テストの成否だけでなく**値そのもの**を突き合わせる検証スクリプトを用意しています。

```bash
# 両者で全モデルを作ってから（品質テストの失敗で下流がスキップされるため build ではなく run を使う）
#   PostgreSQL 側:  uv run dbt run --exclude package:dbt_project_evaluator package:elementary
#   SQL Server 側:  uv run dbt run --exclude package:elementary
# リポジトリルートで
python3 tools/compare_pg_vs_sqlserver_chapter5.py
```

16 項目すべてが `[OK]` になることを確認済みです。特に、手で書き換えた計算ロジックは
集計値ではなく**全行の値**で突き合わせています。

| 検証項目 | 確認内容 |
|---|---|
| `stg_zakka_mall__customers.age` | 15 行すべて一致（`age()` → `datediff` + 誕生日補正の書き換えで 1 歳ずれていないこと） |
| `stg_zakka_mall__products.profit_margin` | 23 行すべて一致（`::numeric(10,2)` → `cast(... as decimal(10,2))` で丸め位置がずれていないこと） |
| `dim_customers` の金額 3 列 | 15 行すべて一致（`total_amount` / `avg_order_amount` / `customer_lifetime_value`） |
| `dim_products` の売上・利益 | 23 行すべて一致 |
| `fct_orders.payment_method` | 34 行すべて一致（`array_agg(... nulls last)[1]` → `row_number()` の書き換え）。同一注文内で `payment_date` が同値の行が存在しないことも併せて確認済み（存在すると順序依存になる） |
| `quality_assessment` / `quality_dashboard` / `business_impact_matrix` | 全行一致 |
| 利益率テストが検出する商品 ID | **16 件が完全一致**（件数が同じだけでなく、同じ商品を指していること） |

### 商品名重複の検出数が 1 件と 2 件で違う理由

移植のバグではなく、**照合順序（collation）の違い**によるものです。

サンプルデータには次の 2 行が含まれます。

| product_id | product_name | 6 文字目 |
|---|---|---|
| 12 | `ボールペン 黒` | 半角スペース (U+0020) |
| 13 | `ボールペン　黒` | 全角スペース (U+3000) |

- PostgreSQL（`--locale=C`）はバイト単位で比較するため、**別の値**として扱う
- SQL Server（`Japanese_CI_AS`）は半角・全角スペースを**同一視**するため、**重複として検出する**

実際に確認できます。

```sql
SELECT
  CASE WHEN N'ボールペン 黒' = N'ボールペン　黒' THEN 'EQUAL' ELSE 'DIFF' END AS default_collation,
  CASE WHEN N'ボールペン 黒' COLLATE Japanese_BIN2 = N'ボールペン　黒' COLLATE Japanese_BIN2
       THEN 'EQUAL' ELSE 'DIFF' END AS binary_collation;
-- default_collation = EQUAL, binary_collation = DIFF
```

本章の主題である「表記ゆれの検出」という観点では、SQL Server のほうが 1 件多く
見つけていることになります。PostgreSQL と同じ結果にしたい場合は、比較対象の列に
`COLLATE Japanese_BIN2` を明示してください（ただし本書の意図としては、
この差そのものが「基盤によってデータ品質の見え方が変わる」実例です）。

## PostgreSQL 版との差異

### 等価に置き換えたもの

chapter4 と共通の型・関数の読み替えは
[chapter4/README.sqlserver.md の差異表](../chapter4/README.sqlserver.md#postgresql-版との差異)を
参照してください。本章に固有のものは次のとおりです。

| PostgreSQL | SQL Server | 箇所 |
|---|---|---|
| `age(a, b)` から年を取り出す | `datediff(year, ...)` + 誕生日未到来なら 1 引く | `stg_zakka_mall__customers` の `age` |
| `stddev(x)` | `stdev(x)` | 異常検知マクロ、`dbt_expectations` |
| `date_trunc('day', x)` | `datetrunc(day, x)` | 異常検知マクロ |
| `extract(epoch from (a - b)) / 3600` | `datediff(second, b, a) / 3600.0` | データ鮮度チェック |
| `date_part('year', x)` | `datepart(year, x)` | 年齢整合性テスト |
| `array_agg(x order by y desc nulls last)[1]` | `row_number() over (...)` で 1 位を取り出す | `fct_orders` の最新支払い方法 |
| `split_part(x, '@', 2)` | `right(x, len(x) - charindex('@', x))` | メールドメイン検証 |
| `length(x)` | `len(x)` | 文字列長テスト |
| `~ '正規表現'` | `like` パターン + `len()` | 電話番号フォーマット検証 |
| `case ... then <真偽式>` | 上限値を `case` で選び、比較は外に出す | パーセンテージ範囲テスト |

### やむを得ず変えたもの

| 箇所 | 内容 | 理由 |
|---|---|---|
| `dbt_project_evaluator` | **導入していない** | パッケージの README が対応アダプタを BigQuery / Databricks・Spark / PostgreSQL / Redshift / Snowflake / DuckDB / Trino と明記しており、SQL Server は含まれない。実際に `staging/graph` 配下が予約語・真偽値リテラル・seed 型で失敗する |
| `dbt_expectations` の一部 | `macros/sqlserver__dbt_expectations.sql` で差し替え | 真偽値を列として SELECT し `= true` で比較する作りのため T-SQL では動かない。`expression_is_true` / `truth_expression` を差し替えることで、その上に乗る多くのテストが動くようになる |
| `dbt_date` の `convert_timezone` | `macros/sqlserver__dbt_date.sql` で差し替え | `dbt_date` に `sqlserver__` 実装が 1 つも無く、既定実装が T-SQL に存在しない `convert_timezone()` を呼ぶ |
| 中央値・分位点のテスト | `dbt_expectations.expect_column_median_to_be_between` → 本プロジェクトの `expect_column_median_between` | T-SQL の `percentile_cont` は解析関数で必ず `OVER` 句を要求し、集約関数として使えない。これらは `adapter.dispatch` を経由しない `{% test %}` 定義なので差し替えられず、同等のテストを自前で用意している |
| モデル契約の `data_type` | `varchar` → `nvarchar(n)`、`numeric` → `decimal` | **長さを省いた `varchar` は SQL Server では `varchar(1)` になり、日本語が黙って切り詰められる**。長さの明示は必須 |
| seed の `column_types` | 同上 | 同じ理由。`business_impact.csv` が `varchar(1)` で作られていた |
| unit test の真偽値 fixture | `is_active: true` → `is_active: "1"` | dbt が BIT 列の fixture を Python の `True` に正規化し、`列名 'True' が無効です` になる。文字列で渡すと `try_cast('1' as bit)` になり通る |
| staging の ID 列 | `cast(customer_id as bigint) as customer_id` | SQL Server の `SELECT INTO` は元の列の IDENTITY 属性を引き継ぐ。そのまま snapshot の入力にすると `IDENTITY_INSERT が OFF のときは明示的な値を挿入できません` で失敗する |
| 異常検知マクロ | CTE を使わず派生テーブルで実装 | 呼び出し側で `with x as ( {{ macro() }} )` と展開されるため、マクロが `with` を出力すると CTE が入れ子になり T-SQL では構文エラーになる |
| `quality_assessment` / `quality_dashboard` の `order by` | 削除 | 同上 |
| `business_impact_matrix` の `order by` | 削除 | T-SQL ではテーブルを作る SELECT・派生テーブル・CTE・ビューの中に `ORDER BY` を書けない |
| `fct_orders` の集約 | `nullif(max(case ... else '' end), '')` | `case` の `else` を省くと NULL を含む集約になり、`ANSI_WARNINGS` の下で「NULL 値は集計またはその他の SET 演算で削除されました」がエラーとして返る |

## つまずきやすい点

**seed の型を変えたのに反映されない**
dbt は CSV に変更が無ければ既存テーブルを再利用します。`uv run dbt seed --full-refresh` で
作り直してください。

**snapshot の型を変えたのに反映されない**
`dbt build --full-refresh` は snapshot を作り直しません。手で `DROP TABLE` してから
`dbt snapshot` を実行してください。

**日本語が `?` になる / 切り詰められる**
`data_type` や `column_types` に長さを省いた `varchar` を書いていないか確認してください。
SQL Server では `varchar(1)` と解釈されます。日本語は `nvarchar(n)` を使ってください。

**絵文字が `??` になる**
`N` を付けない文字列リテラルは VARCHAR（データベースの既定コードページ）として
解釈され、表現できない文字は**エラーにならず黙って `?` に置き換えられます**。
日本語は照合順序が日本語なら通ることが多いため見逃しやすい一方、絵文字のような
BMP 外の文字は確実に壊れます（実際に `quality_dashboard` の
`'🟡 Minor Issues'` が `'?? Minor Issues'`＝`0x3F3F` になっていました）。

機械的に洗い出すスクリプトを用意しています。

```bash
# リポジトリルートで
python3 tools/check_nonascii_literals.py chapter5/dbt_project_sqlserver
```

**`dbt build` だと下流モデルが作られない**
本章は品質テストが意図的に失敗するため、その下流モデル（`dim_products` /
`quality_assessment` など）は `dbt build` ではスキップされます。これは PostgreSQL 版でも
同じ挙動です。モデルだけ作りたい場合は `dbt run` を使ってください。


## 動作を確認したツール

本章で使うツールのうち、SQL Server 上で実際に実行して動作を確認したものは次のとおりです。

| ツール | 結果 |
|---|---|
| `dbt build` / `dbt run` / `dbt snapshot` / `dbt test` | 動作する |
| `dbt-osmosis yaml refactor --dry-run --check` | 動作する |
| `edr report`（Elementary のレポート生成） | 動作する（`edr_target/elementary_report.html` が生成される） |
| `sqlfluff lint`（`dialect = tsql`） | 動作する。構文解析エラー（PRS / TMP / LXR）は 0 件。残る指摘は `ST06` / `LT02` / `ST01` のスタイル規則のみで、いずれも書籍の PostgreSQL 版の SQL に元からあるもの（列の並び順・`else null`）であり、移植で持ち込んだものではない |
| `dbt_project_evaluator` | **動作しない**（SQL Server 非対応。前掲の差異表を参照） |
