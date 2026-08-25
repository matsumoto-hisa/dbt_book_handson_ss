# 付録A セマンティックレイヤー — SQL Server 版ハンズオン環境

## 先に結論

**本付録の主題である MetricFlow（`mf` CLI）は SQL Server に対応していません。**
ローカルでもクラウドでも、SQL Server 系のエンジンでは動きません。

一方で、その土台となる**ディメンショナルモデルの構築は SQL Server で完全に動作します**
（146 個のモデル・テストがすべて成功し、PostgreSQL 版と値が一致することも確認済み）。

したがって本付録の SQL Server 版は次の切り分けになります。

| 範囲 | SQL Server での可否 |
|---|---|
| `models/staging/` — ステージング層 | **動作する** |
| `models/dimensional/` — ディメンショナルモデル（dim / fct） | **動作する** |
| `models/semantic_layer/` — セマンティックモデル・メトリクス定義（`sem_*.yml`） | 定義の解析は通るが**クエリできない** |
| `mf validate-configs` / `mf list` / `mf query` | **動作しない** |

### 根拠

MetricFlow が対応するエンジンは、パッケージ本体の
`metricflow/protocols/sql_client.py` にある `SqlEngine` 列挙で定義されています。

```python
class SqlEngine(Enum):
    BIGQUERY = "BigQuery"
    DUCKDB = "DuckDB"
    REDSHIFT = "Redshift"
    POSTGRES = "Postgres"
    SNOWFLAKE = "Snowflake"
    DATABRICKS = "Databricks"
    TRINO = "Trino"
```

SQL Server も Azure SQL Database も Microsoft Fabric も含まれていません。
アダプタを差し替えれば動く、という類の問題ではなく、対応エンジンそのものが限られています。

### どうするか（推奨順）

1. **セマンティックレイヤーの学習は PostgreSQL 版で行う。**
   本付録は Docker Compose だけで完結し、AWS もクラウドも不要です。
   ローカルで完結させたいという要件を満たしたうえで、`mf query` まで一通り体験できます。
   → [appendixA/README.md](README.md) のとおりに実施してください。

2. **ディメンショナルモデルの部分だけ SQL Server で確認する。**
   本ドキュメントの手順です。社内の Windows + SQL Server 運用に載せる観点では、
   実際に載せることになるのはこの層なので、こちらを SQL Server で確認する意味はあります。

3. **どうしても Azure 上で MetricFlow を動かしたい場合。**
   SQL Server 系は選べないため、MetricFlow が対応するエンジンを使うことになります。
   Azure では次の 2 つが現実的です。

   | 選択肢 | 位置づけ |
   |---|---|
   | **Azure Database for PostgreSQL — フレキシブル サーバー** | 本付録をそのまま動かせる。学習・検証用途ならこれが最短。マネージドの PostgreSQL なので、ローカルの Compose 版と同じモデル・同じ `mf` コマンドがそのまま通る |
   | **Azure Databricks** | MetricFlow 対応エンジンのうち、分析基盤として本格的に使えるもの。ただし SQL Server からのデータ移送が別途必要になり、社内の Windows + SQL Server 運用とは別系統の基盤になる |

   いずれも「SQL Server の上でセマンティックレイヤーを動かす」ことにはならない点に
   注意してください。SQL Server を分析基盤の中心に据えるなら、メトリクス定義は
   MetricFlow ではなく BI ツール側（Power BI のセマンティックモデルなど）に持たせる、
   という設計判断のほうが素直です。

---

## 環境構築（ディメンショナルモデルまで）

PostgreSQL 版のファイルには一切手を入れていません。両方を同時に起動して比較できます。

| | PostgreSQL 版（書籍本編） | SQL Server 版（本ドキュメント） |
|---|---|---|
| Compose | `compose.yml` | `compose.sqlserver.yml` |
| 初期化 SQL | `init-scripts/` | `init-scripts-sqlserver/` |
| dbt プロジェクト | `dbt_project/` | `dbt_project_sqlserver/` |
| DB ポート | 5432 | 1435 |

> chapter4（1433）・chapter5（1434）と同時に起動できるようポートをずらしています。
> ただし SQL Server は 1 インスタンスあたり 2GB 程度のメモリを要求します。
> 複数章を同時に起動すると `リソース プール 'default' でクエリ実行のためのメモリ
> リソースを待機中にタイムアウトが発生しました` で失敗するので、使わない章は
> `docker compose -f compose.sqlserver.yml stop` で止めてください。

### 前提条件

chapter4 と同じです。**Docker Desktop の Rosetta 有効化**と **ODBC ドライバのインストール**が
必要です。[chapter4/README.sqlserver.md の「前提条件」](../chapter4/README.sqlserver.md#前提条件)を
参照してください。

### 1. SQL Server の起動

```bash
cd appendixA

docker compose -f compose.sqlserver.yml up -d
docker compose -f compose.sqlserver.yml logs mssql-init
```

```
init-scripts-sqlserver/
├── 00_database.sql               # データベースと dbt 用ログインの作成
├── 01_ddl.sql                    # テーブル定義（DDL）
├── 02_triggers.sql               # トリガー
├── 03_sample_data_master.sql     # マスタデータ
├── 04_sample_data_products.sql   # 商品データ
├── 05_sample_data_orders.sql     # 取引データ
└── 06_dbt_schemas.sql            # dbt が書き込むスキーマの事前作成
```

`03`〜`05` は PostgreSQL 版から `tools/pg_to_tsql_data.py` で自動生成しています。

```bash
# リポジトリルートで実行
python3 tools/pg_to_tsql_data.py appendixA/init-scripts/02_sample_data_master.sql   appendixA/init-scripts-sqlserver/03_sample_data_master.sql
python3 tools/pg_to_tsql_data.py appendixA/init-scripts/03_sample_data_products.sql appendixA/init-scripts-sqlserver/04_sample_data_products.sql
python3 tools/pg_to_tsql_data.py appendixA/init-scripts/04_sample_data_orders.sql   appendixA/init-scripts-sqlserver/05_sample_data_orders.sql
```

### 2. dbt プロジェクトのセットアップと実行

```bash
cd appendixA/dbt_project_sqlserver

uv sync
export DBT_PROFILES_DIR=$PWD   # PowerShell では $env:DBT_PROFILES_DIR = $PWD

uv run dbt debug
uv run dbt deps
uv run dbt build
```

`Done. PASS=146 WARN=0 ERROR=0 SKIP=0` になれば成功です。

`models/semantic_layer/` の `sem_*.yml` はそのまま残してあります。dbt 本体は
セマンティックモデルの定義を解析できるため `dbt build` は通りますが、
前述のとおり `mf` コマンドは使えません。

### 3. 停止と破棄

```bash
docker compose -f compose.sqlserver.yml down      # 停止（データは残る）
docker compose -f compose.sqlserver.yml down -v   # データごと破棄
```

`down`（`-v` なし）で止めた場合、次の `up -d` では初期化コンテナが
「初期化済み」と判断して何もしません（`==> already initialized; skipping` と出ます）。
データを作り直したいときは `down -v` してください。

## PostgreSQL 版との一致を確認する

```bash
# 比較用の PostgreSQL を 5435 番で起動
docker run -d --name apdx_pg_oracle \
  -e POSTGRES_DB=dbt_demo -e POSTGRES_USER=dbt_user -e POSTGRES_PASSWORD=dbt_password \
  -e POSTGRES_INITDB_ARGS="--encoding=UTF-8 --locale=C" -p 5435:5432 \
  -v "$PWD/appendixA/init-scripts:/docker-entrypoint-initdb.d:ro" postgres:17.5

# profiles.yml の port を 5435 にしたもので appendixA/dbt_project 側を dbt build したうえで、
# リポジトリルートで
python3 tools/compare_pg_vs_sqlserver_appendixa.py
```

10 項目すべてが `[OK]` になることを確認済みです（件数・金額合計・曜日分布・
日本語の商品名/顧客名など）。

なお `dim_customers 地域分布` は**並び順だけ**が両者で違います。値と件数は完全に一致します。
日本語を `order by` したとき、PostgreSQL（`--locale=C`）はバイト順、
SQL Server（`Japanese_CI_AS`）は日本語の照合順で並べるためです。

## PostgreSQL 版との差異

DDL とサンプルデータは chapter4 と同一のため、型・関数の読み替えは
[chapter4/README.sqlserver.md の差異表](../chapter4/README.sqlserver.md#postgresql-版との差異)が
そのまま当てはまります。本付録に固有のものは次のとおりです。

| 箇所 | PostgreSQL | SQL Server | 理由 |
|---|---|---|---|
| `dbt-metricflow` | 依存に含む | **含まない** | SQL Server 非対応（冒頭参照） |
| `stg_zakka_mall__customers` の継続期間セグメント | `'...'::date - interval '1 year'` | `dateadd(year, -1, cast('...' as date))` | 型キャストと期間演算の読み替え |
| `dbt_utils.date_spine` | 既定実装 | `macros/sqlserver__date_spine.sql` に差し替え | 既定実装は CTE を入れ子にするため T-SQL では動かない。SQL Server 2022 の `GENERATE_SERIES` で置き換え |
| スキーマ名 | `analytics_dimensional` など | 同左（`macros/generate_schema_name.sql` で明示的に合わせている） | dbt-sqlserver の既定は接頭辞を付けないため |
