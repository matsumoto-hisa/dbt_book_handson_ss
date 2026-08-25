# 第4章 実践的データモデリング — SQL Server 版ハンズオン環境

書籍本編の chapter4 は PostgreSQL を前提にしています。本ドキュメントは、**同じ内容を
SQL Server（Microsoft SQL Server 2022）で、Mac 上のローカル環境だけで**実施するための
追加手順です。

社内で Windows Server + SQL Server 上に dbt を載せる運用を見据え、**ローカルで通した
ものをそのまま Windows サーバへ持っていける**構成にしています（後述の「Windows サーバへ
持っていく」節を参照）。

PostgreSQL 版のファイルには一切手を入れていません。両方を同時に起動して比較できます。

| | PostgreSQL 版（書籍本編） | SQL Server 版（本ドキュメント） |
|---|---|---|
| Compose | `compose.yml` | `compose.sqlserver.yml` |
| 初期化 SQL | `init-scripts/` | `init-scripts-sqlserver/` |
| dbt プロジェクト | `dbt_project/` | `dbt_project_sqlserver/` |
| DB ポート | 5432 | 1433 |

## 前提条件

### 1. Docker Desktop で Rosetta を有効にする（Apple Silicon の Mac は必須）

`mcr.microsoft.com/mssql/server` に **arm64 ビルドは存在しません**。Apple Silicon の Mac では
amd64 イメージを Rosetta で動かします。

**Docker Desktop → Settings → General →「Use Rosetta for x86_64/amd64 emulation」を ON** に
して Docker Desktop を再起動してください。

有効にしないと、コンテナは起動直後に次のエラーで即死します。

```
sqlservr: Invalid mapping of address 0x... in reserved address space below 0x400000000000.
```

> Intel Mac / Windows / Linux ではこの設定は不要です。

### 2. ODBC ドライバを入れる

dbt から SQL Server へ接続するには、Python の `pyodbc` が呼び出す ODBC ドライバが
**ホスト側**に必要です。コンテナの中には入っていません。

```bash
brew install unixodbc
HOMEBREW_ACCEPT_EULA=Y brew install microsoft/mssql-release/msodbcsql18 microsoft/mssql-release/mssql-tools18
```

入れずに `dbt debug` を実行すると、次のように「接続情報が誤っている」ようにしか見えない
エラーが出ます。原因は資格情報ではなくドライバの不在です。

```
Library not loaded: /opt/homebrew/opt/unixodbc/lib/libodbc.2.dylib
```

## 環境構築

### 1. SQL Server の起動

```bash
cd chapter4

docker compose -f compose.sqlserver.yml up -d

# 起動確認（sqlserver が healthy、mssql-init が exited(0) になれば完了）
docker compose -f compose.sqlserver.yml ps
docker compose -f compose.sqlserver.yml logs mssql-init
```

SQL Server の公式イメージには PostgreSQL の `docker-entrypoint-initdb.d` に相当する
初期化フックがありません。そのため `mssql-init` という使い捨てコンテナを別に用意し、
SQL Server が healthy になってから初期化 SQL を順番に流しています。

```
init-scripts-sqlserver/
├── 00_database.sql               # データベースと dbt 用ログインの作成
├── 01_ddl.sql                    # テーブル定義（DDL）
├── 02_triggers.sql               # トリガー（updated_at 自動更新、カテゴリ階層、注文番号採番）
├── 03_sample_data_master.sql     # マスタデータ（カテゴリ、仕入先、顧客、住所）
├── 04_sample_data_products.sql   # 商品データ（商品、在庫）
├── 05_sample_data_orders.sql     # 取引データ（注文、支払い、配送）
└── 06_dbt_schemas.sql            # dbt が書き込むスキーマの事前作成
```

`03`〜`05` は PostgreSQL 版の同名データから `tools/pg_to_tsql_data.py` で自動生成しています。
手で編集せず、元ファイルを直してから再生成してください。

```bash
# リポジトリルートで実行
python3 tools/pg_to_tsql_data.py chapter4/init-scripts/02_sample_data_master.sql   chapter4/init-scripts-sqlserver/03_sample_data_master.sql
python3 tools/pg_to_tsql_data.py chapter4/init-scripts/03_sample_data_products.sql chapter4/init-scripts-sqlserver/04_sample_data_products.sql
python3 tools/pg_to_tsql_data.py chapter4/init-scripts/04_sample_data_orders.sql   chapter4/init-scripts-sqlserver/05_sample_data_orders.sql
```

### 2. データの確認（オプション）

pgAdmin に相当する GUI は用意していません。`sqlcmd` で確認できます。

```bash
docker exec -it dbt_zakka_mall_mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U dbt_user -P 'dbtP@ssw0rd!' -d dbt_demo -C -I \
  -Q "SELECT TOP 5 product_id, product_name, unit_price FROM zakka_mall.product ORDER BY product_id"
```

GUI が欲しい場合は [Azure Data Studio](https://learn.microsoft.com/sql/azure-data-studio/) か
VS Code の SQL Server 拡張から `localhost,1433` / `dbt_user` / `dbtP@ssw0rd!` で接続してください
（自己署名証明書のため「サーバー証明書を信頼する」を有効にする必要があります）。

### 3. dbt プロジェクトのセットアップ

```bash
cd chapter4/dbt_project_sqlserver

uv sync
export DBT_PROFILES_DIR=$PWD   # PowerShell では $env:DBT_PROFILES_DIR = $PWD

uv run dbt debug
uv run dbt deps
```

### 4. モデルの構築

```bash
uv run dbt build
```

`Done. PASS=225 WARN=0 ERROR=0 SKIP=0` になれば成功です。

### 5. SCD Type 2 の履歴管理を確認する（書籍の Phase 4 相当）

```bash
uv run dbt run-operation add_sample_data_changes
uv run dbt run --select base_dim_customers base_dim_products
uv run dbt snapshot
uv run dbt run --select marts.core
```

`dim_customers` に新旧 2 バージョンが並べば成功です。

```bash
docker exec -it dbt_zakka_mall_mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U dbt_user -P 'dbtP@ssw0rd!' -d dbt_demo -C -I \
  -Q "SELECT customer_id, email, customer_status, valid_from, valid_to
      FROM analytics_marts_core.dim_customers WHERE customer_id = 1 ORDER BY valid_from"
```

### 6. 停止と破棄

```bash
docker compose -f compose.sqlserver.yml down      # 停止（データは残る）
docker compose -f compose.sqlserver.yml down -v   # データごと破棄
```

`down`（`-v` なし）で止めた場合、次の `up -d` では初期化コンテナが
「初期化済み」と判断して何もしません（`==> already initialized; skipping` と出ます）。
データを作り直したいときは `down -v` してください。

## PostgreSQL 版との一致を確認する

「`dbt build` が通ったこと」は移植が正しいことを意味しません。行数が合っていても
日本語が `?` に化けていたり、曜日が 1 日ずれていたりします。そこで PostgreSQL 版を
正解として、両者の集計結果を突き合わせる検証スクリプトを用意しています。

```bash
# 比較用の PostgreSQL を 5433 番で起動（5432 が空いていれば compose.yml でも可）
docker run -d --name ch4_pg_oracle \
  -e POSTGRES_DB=dbt_demo -e POSTGRES_USER=dbt_user -e POSTGRES_PASSWORD=dbt_password \
  -e POSTGRES_INITDB_ARGS="--encoding=UTF-8 --locale=C" -p 5433:5432 \
  -v "$PWD/chapter4/init-scripts:/docker-entrypoint-initdb.d:ro" postgres:17.5

# PostgreSQL 版で dbt build（profiles.yml の port を 5433 にしたものを使う）
# その後、リポジトリルートで
python3 tools/compare_pg_vs_sqlserver.py
```

20 項目すべてが `[OK]` になることを確認済みです（件数・金額合計・RFM セグメント分布・
曜日名分布・日本語の商品名・カテゴリ階層パスなど）。

**比較は「初期状態のデータ」同士で行ってください。** 手順 5 の
`dbt run-operation add_sample_data_changes` を実行すると、SQL Server 側だけに
顧客・商品・注文が追加され、既存レコードの属性も変更されます。その状態で比較すると
当然どの項目も一致せず、移植を間違えたように見えます。比較する前に

```bash
docker compose -f compose.sqlserver.yml down -v
docker compose -f compose.sqlserver.yml up -d
```

でデータを作り直してから `dbt build` してください。

なお `dim_customers 地域分布` のように日本語で `order by` する項目は、**並び順だけ**が
両者で違うことがあります。値と件数は一致します（PostgreSQL の `--locale=C` はバイト順、
SQL Server の `Japanese_CI_AS` は日本語の照合順で並べるため）。検証スクリプトは
この場合「並び順のみ相違」と書き添えたうえで一致として扱います。

## Windows サーバへ持っていく

`profiles.yml` の `prod` ターゲットは、**モデルを一切変えずに接続先だけを環境変数で
差し替える**構成にしています。ローカルで通ったものをそのまま社内の Windows サーバへ
向けられます。

```bash
export DBT_HOST=sqlserver.example.local
export DBT_DATABASE=dbt_demo
export DBT_SCHEMA=analytics
export DBT_USER=dbt_user
export DBT_PASSWORD='...'

uv run dbt build --target prod
```

Windows サーバ上で実行し、実行ユーザーの権限でそのまま接続する（Windows 統合認証）
場合は、`profiles.yml` の `prod` から `user` / `password` を削除して
`windows_login: true` を有効にしてください。社内の Windows + SQL Server 運用では
こちらが一般的です。Azure SQL Database に向ける場合は `authentication:
ActiveDirectoryPassword` などを使います。いずれも `profiles.yml` にコメントで
記載しています。

なお `00_database.sql` はハンズオン用に `dbt_user` を `db_owner` にしています。
本番サーバでは `db_ddladmin` / `db_datawriter` / `db_datareader` 程度に絞ってください。

## PostgreSQL 版との差異

移植にあたって等価に置き換えた点と、SQL Server の制約でやむを得ず変えた点を分けて記載します。
詳細は各ファイルのコメントに書いています。

### 等価に置き換えたもの（結果は同じ）

| PostgreSQL | SQL Server | 備考 |
|---|---|---|
| `CREATE TYPE ... AS ENUM` | `NVARCHAR` + `CHECK (col IN (...))` | 8 個の ENUM すべて |
| `BIGINT GENERATED ALWAYS AS IDENTITY` | `BIGINT IDENTITY(1,1)` | |
| `TIMESTAMPTZ` / `NOW()` | `DATETIMEOFFSET(6)` / `SYSDATETIMEOFFSET()` | |
| `BOOLEAN` | `BIT` | T-SQL に真偽値型は無い。下流は `= 1` で比較 |
| `NUMERIC(10,2)` | `DECIMAL(10,2)` | |
| `TEXT` / `VARCHAR` | `NVARCHAR(MAX)` / `NVARCHAR(n)` | 日本語のため N 付き必須 |
| `JSONB` | `NVARCHAR(MAX)` + `CHECK (ISJSON(col) = 1)` | 5 列 |
| `LTREE` + GiST | `NVARCHAR(400)`（`.` 区切り）+ 通常インデックス | 階層パスの値は同一 |
| `GENERATED ALWAYS AS (...) STORED` | `AS (...) PERSISTED` | 計算列。staging はこの物理保証を前提に検証を省いている |
| `extract(year from d)` | `datepart(year, d)` | |
| `extract(week from d)` | `datepart(iso_week, d)` | PostgreSQL の `week` は ISO 週番号 |
| `date` 同士の減算 | `datediff(day, a, b)` | |
| `current_date - interval '30 days'` | `dateadd(day, -30, cast(sysdatetime() as date))` | |
| `date_trunc('month', d) + interval '1 month' - interval '1 day'` | `eomonth(d)` | |
| `'Q' \|\| x` | `concat('Q', x)` | |
| `x::date` | `cast(x as date)` | |
| 部分インデックス（`WHERE is_default = TRUE`） | フィルター選択されたインデックス（`WHERE is_default = 1`） | |

### やむを得ず変えたもの（挙動に差が出る）

| 箇所 | PostgreSQL | SQL Server | 理由 |
|---|---|---|---|
| `intermediate` のマテリアライゼーション | `ephemeral` | `view` | ephemeral は参照側に CTE として差し込まれる。dbt の汎用テストは `select count(*) from ( ... )` に包むが、T-SQL は WITH をサブクエリ内に置けず必ず構文エラーになる |
| `dbt_utils.date_spine` | 既定実装 | `macros/sqlserver__date_spine.sql` に差し替え | dbt_utils の既定実装は CTE を入れ子にするため T-SQL では動かない。SQL Server 2022 の `GENERATE_SERIES` で置き換え。**SQL Server 2019 以前では動かない** |
| `dim_dates.date_day` の型 | `timestamp` | `date` | 上記差し替えの結果。日付としての値と下流の結果は完全に一致する |
| `extract(dow from d)` | 0 = 日曜 | `datediff(day, '1900-01-07', d) % 7` | `datepart(weekday, ...)` は `SET DATEFIRST` に依存し、環境によって曜日が静かに 1 日ずれる。日曜である 1900-01-07 起点にすることで設定に左右されなくする |
| 郵便番号の検証 | 正規表現 `!~ '^[0-9]{3}-?[0-9]{4}$'` | `LIKE` パターン 2 種 + `len()` | SQL Server 2022 に正規表現関数は無い（`REGEXP_LIKE` は 2025 以降）。`LIKE` は長さを縛らないため `len()` の併用が必須 |
| `order_number` の採番 | `BEFORE INSERT` トリガー | 既定値でプレースホルダを入れ、`AFTER INSERT` トリガーが書き換え | T-SQL に `BEFORE` トリガーは無く、`AFTER` では `NOT NULL` 制約に間に合わない。最終的な採番結果は同一 |
| `category_path` の生成 | `BEFORE` 行トリガーで親を参照 | `AFTER` トリガーが再帰 CTE で部分木をまとめて再計算 | 同上。同一 INSERT 文の中に親子が混在しても正しく解決できる |
| 在庫の低残インデックス | 部分インデックス（列同士の比較） | 被覆インデックス（`INCLUDE`） | T-SQL のフィルター述語は列同士の比較も計算列の参照も許さない |
| スキーマ名 | `analytics_marts_core` など | 同左（`macros/generate_schema_name.sql` で明示的に合わせている） | dbt-sqlserver の既定は接頭辞を付けず `marts_core` になるため、書籍と食い違わないよう上書きしている |
| dbt のスレッド | 事前作成不要 | `06_dbt_schemas.sql` でスキーマを事前作成 | T-SQL に `CREATE SCHEMA IF NOT EXISTS` が無く、複数スレッドが同時に作ろうとして片方が落ちる |

## つまずきやすい点

**日本語が `?` になる**
文字列カラムが `VARCHAR` になっているか、文字列リテラルに `N` が付いていません。
`NVARCHAR` と `N'...'` の両方が必要です。特に `stg_zakka_mall__customer_addresses.sql` の
`region` 判定は日本語リテラルとの比較なので、`N` を落とすと全件が `その他` に落ち、
`is_valid_record` が 0 になって顧客ディメンションが空になります。

**`sqlcmd` で計算列やフィルター選択されたインデックスが作れない**
`sqlcmd` の既定は `QUOTED_IDENTIFIER OFF` です。`-I` オプションを付けてください。
`compose.sqlserver.yml` の `mssql-init` では付与済みです。

**Compose の healthcheck がいつまでも unhealthy のまま**
healthcheck の中で `$$VAR` と書いても Compose が展開してしまい、空文字で接続を試みます。
パスワードは直書きしてください。

**Compose の entrypoint でシェルスクリプトが壊れる**
YAML の折り畳みブロック（`>`）は改行を空白に潰すため、`#` コメントが後続行を巻き込んで
コメントアウトします。リテラルブロック（`|`）を使ってください。


## 動作を確認したツール

| ツール | 結果 |
|---|---|
| `dbt build` / `dbt run` / `dbt snapshot` / `dbt run-operation` | 動作する |
| `sqlfluff lint`（`dialect = tsql`） | 動作する。構文解析エラー（PRS / TMP / LXR）は 0 件。残る指摘は `ST06` / `LT02` / `ST01` のスタイル規則のみで、いずれも書籍の PostgreSQL 版の SQL に元からあるもの（列の並び順・`else null`）であり、移植で持ち込んだものではない |

## 非 ASCII リテラルの検査

`N` を付けない文字列リテラルは VARCHAR として解釈され、表現できない文字は
**エラーにならず黙って `?` に置き換えられます**。機械的に洗い出すスクリプトを
用意しています。

```bash
# リポジトリルートで
python3 tools/check_nonascii_literals.py chapter4/dbt_project_sqlserver chapter4/init-scripts-sqlserver
```
