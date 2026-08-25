# 『実践 dbt 入門』ハンズオン（ローカル / SQL Server 版）

『実践 dbt 入門』（技術評論社、2026年）のハンズオンリポジトリを、**社内の Windows Server + SQL Server 運用を見据えて、クラウドを使わずローカルで完結する構成に作り直したもの**です。

<a href="https://gihyo.jp/book/2026/978-4-297-15786-9"><img src="./assets/jissen-dbt_hyo1.jpg" alt="実践 dbt 入門" height="256px"></a>

> [!IMPORTANT]
> **本リポジトリでは AWS を一切使いません。AWS アカウントは不要で、課金も発生しません。**
>
> 書籍本編は Amazon Redshift Serverless / Athena / MWAA を前提にしていますが、
> 社内では AWS を使わないため、混乱を避けるために AWS 前提の内容を取り除いています。
> 詳細は「[書籍本編との違い](#書籍本編との違い)」を参照してください。
> 書籍どおりの AWS 版が必要な場合は、フォーク元の
> [ghmagazine/dbt_book_handson](https://github.com/ghmagazine/dbt_book_handson) を参照してください。

各ハンズオンは書籍本文と合わせて進めることを想定していますが、この README だけを読んでも環境構築から実行まで進められるようにしています。
まず本 README の「[共通の前提条件](#共通の前提条件)」でツールを用意し、続いて各ハンズオンのディレクトリにある README の手順に従ってください。

なお、書籍に関する正誤表やお問い合わせについては、技術評論社の[書籍ページ](https://gihyo.jp/book/2026/978-4-297-15786-9)よりお願いいたします。

## ハンズオン一覧

すべてローカルの Docker だけで完結します。

| ディレクトリ | 対応する章 | 扱う内容 | エンジン | ポート |
| --- | --- | --- | --- | --- |
| [`chapter2/`](chapter2/README.md) | 第 2 章 dbt をはじめよう | `dbt init` から dbt プロジェクトを作り、モデルのビルドまでを体験する | SQL Server 2022 | 1436 |
| [`chapter2-completed/`](chapter2-completed/README.md) | 第 2 章 dbt をはじめよう | 第 2 章の完成済みプロジェクト。答え合わせや参照に使う | SQL Server 2022 | 1436 |
| [`chapter4/`](chapter4/README.md) | 第 4 章 実践的データモデリング | staging / intermediate / marts の 3 層構造とディメンショナルモデルを構築する | PostgreSQL 17 / SQL Server 2022 | 5432 / 1433 |
| [`chapter5/`](chapter5/README.md) | 第 5 章 データ品質管理の実践 | テスト・Model Contracts・Elementary・dbt-osmosis で品質管理体制を作る | PostgreSQL 17 / SQL Server 2022 | 5432 / 1434 |
| [`appendixA/`](appendixA/README.md) | 付録 A セマンティックレイヤーの紹介 | MetricFlow のセマンティックモデルとメトリクスを定義し、`mf` CLI でクエリする | PostgreSQL / SQL Server 2022 | 5432 / 1435 |

**まず動かしてみたい場合は [`chapter2/`](chapter2/README.md) から始めてください。** Jaffle Shop のサンプルデータを SQL Server に入れて、`dbt init` から `dbt build` までを一通り体験できます。

> [!NOTE]
> SQL Server は 1 インスタンスあたり 2GB 程度のメモリを要求します。
> 複数章を同時に起動すると
> `リソース プール 'default' でクエリ実行のためのメモリ リソースを待機中にタイムアウトが発生しました`
> で失敗するため、使わない章は `docker compose down` で止めてください。
> 同時起動できるようポートは章ごとにずらしています。

## 各章の SQL Server 版と PostgreSQL 版

章によって構成が違います。

- **第 2 章**：SQL Server 版のみ（書籍の Redshift 版を置き換えたもの）
- **第 4 章・第 5 章・付録 A**：書籍どおりの PostgreSQL 版と、SQL Server 版を**併設**

第 4 章以降で PostgreSQL 版を残しているのは、書籍本文がそのまま使えるようにするためと、SQL Server 版の結果が正しいことを突き合わせる**基準**として使うためです。

| | PostgreSQL 版（書籍本編） | SQL Server 版 |
|---|---|---|
| Compose | `compose.yml` | `compose.sqlserver.yml` |
| 初期化 SQL | `init-scripts/` | `init-scripts-sqlserver/` |
| dbt プロジェクト | `dbt_project/` | `dbt_project_sqlserver/` |
| 手順書 | `README.md` | `README.sqlserver.md` |

| 章 | SQL Server での状況 |
| --- | --- |
| [第 4 章](chapter4/README.sqlserver.md) | **全機能が動作**（PostgreSQL 版と結果が完全一致することを検証済み） |
| [第 5 章](chapter5/README.sqlserver.md) | **ほぼ全機能が動作**（`dbt-osmosis`・Elementary の `edr report` も動作確認済み。`dbt_project_evaluator` のみ SQL Server 非対応のため除外） |
| [付録 A](appendixA/README.sqlserver.md) | **ディメンショナルモデルのみ動作**（MetricFlow が SQL Server 非対応。代替案は当該 README を参照） |

## 共通の前提条件

### 1. リポジトリの取得

```sh
git clone https://github.com/matsumoto-hisa/dbt_book_handson_ss.git
cd dbt_book_handson_ss
```

### 2. Docker

[Docker Desktop](https://docs.docker.com/get-started/get-docker/) など、`docker compose` が実行できる環境をインストールしてください。

**Apple Silicon の Mac で SQL Server を使う場合、Rosetta の有効化が必須です。** `mcr.microsoft.com/mssql/server` に arm64 ビルドは存在しないため、amd64 イメージを Rosetta で動かします。

**Docker Desktop → Settings → General →「Use Rosetta for x86_64/amd64 emulation」を ON** にして Docker Desktop を再起動してください。有効にしないと、コンテナは起動直後に次のエラーで即死します。

```
sqlservr: Invalid mapping of address 0x... in reserved address space below 0x400000000000.
```

> Intel Mac / Windows / Linux ではこの設定は不要です。PostgreSQL 版だけを使う場合も不要です。

### 3. ODBC ドライバ（SQL Server を使う場合）

dbt から SQL Server へ接続するには、Python の `pyodbc` が呼び出す ODBC ドライバが**ホスト側**に必要です。コンテナの中には入っていません。

```sh
# macOS
brew install unixodbc
HOMEBREW_ACCEPT_EULA=Y brew install microsoft/mssql-release/msodbcsql18 microsoft/mssql-release/mssql-tools18
```

Windows の場合は [Microsoft ODBC Driver for SQL Server](https://learn.microsoft.com/sql/connect/odbc/download-odbc-driver-for-sql-server) をインストールしてください。

入れずに `dbt debug` を実行すると、次のように「接続情報が誤っている」ようにしか見えないエラーが出ます。原因は資格情報ではなくドライバの不在です。

```
Library not loaded: /opt/homebrew/opt/unixodbc/lib/libodbc.2.dylib
```

### 4. uv

Python 環境と依存パッケージの管理には [uv](https://docs.astral.sh/uv/) を使います。

```sh
# macOS / Linux
curl -LsSf https://astral.sh/uv/install.sh | sh
```

```powershell
# Windows (PowerShell)
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
```

## 各ハンズオンの進め方

章のディレクトリでデータベースを起動してから、dbt プロジェクトをセットアップします。

```sh
# 第 2 章（SQL Server 版のみ）
cd chapter2
docker compose up -d
```

```sh
# 第 4 章・第 5 章・付録 A の SQL Server 版
cd chapter4
docker compose -f compose.sqlserver.yml up -d
cd dbt_project_sqlserver
uv sync
export DBT_PROFILES_DIR=$PWD   # PowerShell では $env:DBT_PROFILES_DIR = $PWD
uv run dbt build
```

```sh
# 第 4 章・第 5 章・付録 A の PostgreSQL 版（書籍本編どおり）
cd chapter4
docker compose up -d
cd dbt_project
uv sync
uv run dbt build
```

詳しい手順は各章の README に従ってください。

## 社内の Windows サーバへ持っていく

SQL Server 版の `profiles.yml` には `dev`（ローカルの Docker）と `prod`（社内サーバ）の 2 つのターゲットを用意しています。**モデルを一切変えず、接続先だけを環境変数で差し替える**構成です。

```sh
export DBT_HOST=sqlserver.example.local
export DBT_DATABASE=dbt_demo
export DBT_SCHEMA=analytics
export DBT_USER=dbt_user
export DBT_PASSWORD='...'

uv run dbt build --target prod
```

Windows サーバ上で実行し、実行ユーザーの権限でそのまま接続する（Windows 統合認証）場合は、`profiles.yml` の `prod` から `user` / `password` を削除して `windows_login: true` を有効にしてください。社内の Windows + SQL Server 運用ではこちらが一般的です。Azure SQL Database に向ける場合は `authentication: ActiveDirectoryPassword` などを使います。いずれも `profiles.yml` にコメントで記載しています。

なお各章の初期化スクリプトは、ハンズオン用途のため `dbt_user` を `db_owner` にしています。本番サーバでは `db_ddladmin` / `db_datawriter` / `db_datareader` 程度に絞ってください。

## dbt のバージョンについて

すべての章で dbt Core 1.11 系を使います。
各章の Python 依存は `pyproject.toml` に固定しているため、`uv sync` すればその章に合ったバージョンが入ります。

## クリーンアップ

クラウドリソースを使っていないため、コンテナを止めるだけで完了します。課金は発生しません。

```sh
docker compose down      # 停止（データは残る）
docker compose down -v   # データごと破棄
```

SQL Server 版は `-f compose.sqlserver.yml` を付けてください（第 2 章は不要）。

## 書籍本編との違い

### 取り除いた章

書籍本編のうち、AWS 専用で SQL Server / ローカル環境に置き換えられない章は削除しています。

| 章 | 書籍での内容 | 削除した理由 |
| --- | --- | --- |
| 第 3 章 | テスト・ドキュメント・CI/CD | Amazon Athena 前提。**SQL Server 版で作り直す予定** |
| 第 6 章 | ワークフローエンジンによる dbt の運用 | Amazon MWAA 前提。**ローカル Airflow + SQL Server 版で作り直す予定** |
| 第 7 章 | レイクハウスにおける dbt の活用 | Apache Iceberg / AWS Glue 前提。SQL Server に相当機能がなく作り直し不可 |

削除した内容は git の履歴とフォーク元
（[ghmagazine/dbt_book_handson](https://github.com/ghmagazine/dbt_book_handson)）に残っています。必要になったら参照してください。

第 1 章・第 8 章・付録 B・付録 C には手を動かすハンズオンがないため、元リポジトリにも含まれていません。

### 置き換えた章

| 章 | 書籍 | 本リポジトリ |
| --- | --- | --- |
| 第 2 章 | Redshift Serverless に S3 経由で `COPY` | ローカル SQL Server に `pyodbc` で直接投入 |

投入されるデータ（Jaffle Shop の 935 顧客 / 61,948 注文 / 90,900 明細）と dbt の学習内容は書籍と同じです。

## 移植に使ったツール

`tools/` に、PostgreSQL 版から SQL Server 版を生成・検証するためのスクリプトを置いています。

| スクリプト | 用途 |
| --- | --- |
| `pg_to_tsql_data.py` | サンプルデータの `INSERT` 文を T-SQL へ変換する（`N` 接頭辞・`IDENTITY_INSERT`・日付式の読み替え） |
| `pg_to_tsql_sql.py` | モデル / テスト / マクロの SQL を T-SQL へ変換する。判断が要る構文は変換せず報告する |
| `check_nonascii_literals.py` | `N` 接頭辞の無い非 ASCII 文字列リテラルを検出する（付け忘れると `?` に化けるが、エラーにならないため気づけない） |
| `compare_pg_vs_sqlserver.py` | chapter4 の PostgreSQL 版と SQL Server 版の実行結果を突き合わせる |
| `compare_pg_vs_sqlserver_chapter5.py` | chapter5 について同上 |
| `compare_pg_vs_sqlserver_appendixa.py` | appendixA について同上 |

いずれも「解釈できない構文は黙って捨てず、必ずエラーで止める」方針で書いています。
