-- 計算列 PERSISTED / フィルター選択されたインデックスの作成に必要。
-- sqlcmd の既定は QUOTED_IDENTIFIER OFF のため、ファイル側でも明示しておく。
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/*
第 2 章 ハンズオン用のデータベースと dbt 用ログインを作成する（SQL Server 版）。

書籍本編では CloudFormation で Redshift Serverless を建て、S3 経由で COPY するが、
SQL Server 版ではローカルのコンテナに同じ Jaffle Shop のデータを投入する。
raw テーブルそのものは utils/load_raw_data_sqlserver.py が作成する。
*/
IF DB_ID(N'dbt_demo') IS NULL
BEGIN
    -- Jaffle Shop のデータは英数字のみだが、他章と設定を揃えておく。
    CREATE DATABASE dbt_demo COLLATE Japanese_CI_AS;
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'dbt_user')
BEGIN
    CREATE LOGIN dbt_user WITH PASSWORD = N'dbtP@ssw0rd!', CHECK_POLICY = OFF;
END;
GO

USE dbt_demo;
GO

IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'dbt_user')
BEGIN
    CREATE USER dbt_user FOR LOGIN dbt_user;
    -- ハンズオン用途のため、dbt がスキーマ作成・削除を自由に行えるようにする。
    -- 本番の Windows サーバへ持っていく際は db_ddladmin / db_datawriter 等に絞ること。
    ALTER ROLE db_owner ADD MEMBER dbt_user;
END;
GO

-- raw データ用スキーマ（書籍の jaffle_shop_ch2_raw に対応）
IF SCHEMA_ID(N'jaffle_shop_ch2_raw') IS NULL
    EXEC(N'CREATE SCHEMA jaffle_shop_ch2_raw');
GO

-- dbt が書き込むスキーマ。
-- dbt-sqlserver は必要なスキーマを自分で作るが、threads を 2 以上にすると
-- 複数スレッドが同時に CREATE SCHEMA を投げて片方が落ちる。
-- T-SQL に CREATE SCHEMA IF NOT EXISTS が無いため、あらかじめ作っておく。
IF SCHEMA_ID(N'jaffle_shop_ch2_dev') IS NULL
    EXEC(N'CREATE SCHEMA jaffle_shop_ch2_dev');
GO

-- 初期化完了のマーカー。compose の初期化コンテナがこの有無を見て、
-- 2 回目以降の up では何もしないようにしている。
IF OBJECT_ID(N'dbo.__init_complete') IS NULL
    CREATE TABLE dbo.__init_complete (completed_at DATETIMEOFFSET(6) NOT NULL DEFAULT SYSDATETIMEOFFSET());
GO
INSERT INTO dbo.__init_complete DEFAULT VALUES;
GO
