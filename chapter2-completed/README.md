# 第 2 章 dbt をはじめよう - 完成済みプロジェクト

## 概要

第 2 章のハンズオンの完成済みプロジェクトです。source 定義、staging / marts の各モデル、マクロ、マテリアライゼーション設定がすべて含まれています。1 からプロジェクトを構築せずに、`uv sync` で依存を入れてモデルをビルドすることだけを目的とした最小手順をまとめています。

データウェアハウスには **ローカルの Docker 上で動く Microsoft SQL Server 2022** を使用し、`dbt-sqlserver` adapter から接続します。raw データ（`raw_customers` / `raw_orders` / `raw_items`）は、[`chapter2/`](../chapter2/README.md) の `utils/load_raw_data.py` で投入します。

> [!NOTE]
> 書籍本編では Amazon Redshift Serverless を使いますが、本リポジトリは
> **社内の Windows Server + SQL Server 運用を見据え、クラウドを使わずローカルで完結する構成**に
> 差し替えています。AWS アカウントは不要です。投入されるデータと dbt の学習内容は書籍と同じです。

各手順やモデルの解説は書籍本編を参照してください。`dbt init` からモデルの作成までを自分の手で進めたい場合は、[`chapter2/`](../chapter2/README.md) を参照してください。

## 構成

```
chapter2-completed/
├── README.md
├── pyproject.toml                  # uv プロジェクトの定義
├── uv.lock                         # 依存パッケージのロック
├── .python-version                 # 使用する Python バージョン
└── dbt_project/                    # 完成済みの dbt プロジェクト本体
    ├── .env.sample
    ├── dbt_project.yml
    ├── profiles.yml
    ├── macros/
    │   └── cents_to_dollars.sql
    └── models/
        ├── staging/
        │   └── jaffle_shop/
        │       ├── _jaffle_shop__sources.yml
        │       ├── _jaffle_shop__models.yml
        │       ├── stg_jaffle_shop__customers.sql
        │       ├── stg_jaffle_shop__orders.sql
        │       └── stg_jaffle_shop__items.sql
        └── marts/
            └── sales/
                ├── _sales__models.yml
                ├── customers.sql
                └── orders.sql
```

SQL Server の起動と raw データの投入は [`chapter2/`](../chapter2/README.md) 側の資材を使います（このディレクトリには Compose 定義を置いていません）。

> [!NOTE]
> 書籍本編では、`dbt init` が生成する `~/.dbt/profiles.yml` をそのまま使います。一方この完成済みプロジェクトでは、接続設定をプロジェクトと一緒に配布できるよう、`profiles.yml` を `dbt_project/` 配下に置いています。この構成の考え方は、書籍本編の「profiles.yml の配置」コラムで説明しています。
>
> `profiles.yml` には `dev`（ローカルの Docker）と `prod`（社内の Windows サーバ）の 2 つのターゲットを用意しています。**モデルは一切変えず、接続先だけを環境変数で差し替える**構成です。`.env.sample` はその環境変数の雛形です。

## 前提条件

**Docker と ODBC ドライバ**が必要です。Apple Silicon の Mac では **Docker Desktop の Rosetta 有効化が必須**です。詳細は [`chapter2/README.md` の「前提条件」](../chapter2/README.md#前提条件)を参照してください。

uv のインストールは[ハンズオン共通のセットアップ](../README.md#共通の前提条件)にまとめています。

以降では、特に断りがない限り本ディレクトリ（`chapter2-completed/`）直下でコマンドを実行します。

## 1. SQL Server の起動と raw データの投入

`chapter2/` 側の資材で SQL Server を起動し、Jaffle Shop のデータを投入します。

```sh
cd ../chapter2
docker compose up -d

# 起動確認（sqlserver が healthy、mssql-init が exited(0) になれば完了）
docker compose ps

# Jaffle Shop の CSV を取得して SQL Server にロード
uv run --with pyodbc --python 3.12 python utils/load_raw_data.py

cd ../chapter2-completed
```

完了すると、`dbt_demo` データベースの `jaffle_shop_ch2_raw` スキーマに次の 3 テーブルが作成されます。

```
jaffle_shop_ch2_raw.raw_customers …    935 行
jaffle_shop_ch2_raw.raw_orders    … 61,948 行
jaffle_shop_ch2_raw.raw_items     … 90,900 行
```

## 2. 依存パッケージのインストール

`uv sync` でロックファイルどおりに依存パッケージ（dbt-core / dbt-sqlserver）をインストールします。

```sh
uv sync
```

## 3. dbt プロジェクトの実行

```sh
cd dbt_project
export DBT_PROFILES_DIR=$PWD   # PowerShell では $env:DBT_PROFILES_DIR = $PWD

# 接続確認
uv run --project .. dbt debug

# 全モデルの実行とテスト
uv run --project .. dbt build
```

`Done. PASS=5 WARN=0 ERROR=0 SKIP=0` で終わると、`jaffle_shop_ch2_dev` スキーマに staging の 3 ビューと marts の 2 テーブル（`orders` / `customers`）が作成されます。

結果を確認します。

```sh
docker exec -it dbt_jaffle_shop_mssql /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U dbt_user -P 'dbtP@ssw0rd!' -d dbt_demo -C -I \
  -Q "SELECT COUNT(*) AS customers, SUM(number_of_orders) AS orders FROM jaffle_shop_ch2_dev.customers"
```

`customers = 935` / `orders = 61948` が返れば成功です。

> [!TIP]
> `Login timeout expired` が出る場合は、`docker compose ps`（`chapter2/` 直下）で SQL Server が healthy になっているかを確認してください。
> `Library not loaded: ... libodbc.2.dylib` が出る場合は、ODBC ドライバが入っていません。
> `SSL Provider: The certificate chain was issued by an authority that is not trusted` が出る場合は、`profiles.yml` の `trust_cert: true` が抜けています。

## 社内の Windows サーバへ向ける

`profiles.yml` の `prod` ターゲットは、**モデルを一切変えずに接続先だけを環境変数で差し替える**構成にしています。

```sh
export DBT_HOST=sqlserver.example.local
export DBT_DATABASE=dbt_demo
export DBT_SCHEMA=jaffle_shop_ch2_dev
export DBT_USER=dbt_user
export DBT_PASSWORD='...'

uv run --project .. dbt build --target prod
```

Windows サーバ上で実行し、実行ユーザーの権限でそのまま接続する（Windows 統合認証）場合は、`profiles.yml` の `prod` から `user` / `password` を削除して `windows_login: true` を有効にしてください。社内の Windows + SQL Server 運用ではこちらが一般的です。

## ビルド成果物のクリーンアップ

```sh
uv run --project .. dbt clean
```

## ハンズオンのクリーンアップ

クラウドリソースは使っていないため、コンテナを止めるだけで完了します。課金は発生しません。

```sh
cd ../../chapter2
docker compose down      # 停止（データは残る）
docker compose down -v   # データごと破棄
```

## 関連ディレクトリ

- [`chapter2/`](../chapter2/README.md): dbt プロジェクトを 1 から構築するハンズオン。`uv init` や `dbt init`、モデルの作成を含む、書籍本編に沿った手順をまとめています。
