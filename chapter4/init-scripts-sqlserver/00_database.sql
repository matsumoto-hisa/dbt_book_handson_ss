-- 計算列 PERSISTED / フィルター選択されたインデックスの作成に必要。
-- sqlcmd の既定は QUOTED_IDENTIFIER OFF のため、ファイル側でも明示しておく。
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/*
データベースと dbt 用ログインの作成
PostgreSQL 版の compose.yml における POSTGRES_DB / POSTGRES_USER 相当の初期化。
*/
IF DB_ID(N'dbt_demo') IS NULL
BEGIN
    -- 日本語の商品名・顧客名を扱うため日本語照合順序で作成する。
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
