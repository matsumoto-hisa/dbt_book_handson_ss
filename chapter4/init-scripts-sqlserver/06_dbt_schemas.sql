-- 計算列 PERSISTED / フィルター選択されたインデックスの作成に必要。
-- sqlcmd の既定は QUOTED_IDENTIFIER OFF のため、ファイル側でも明示しておく。
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/*
dbt が書き込むスキーマを事前に作成する。

dbt-sqlserver は必要なスキーマを実行時に自分で作るが、threads を 2 以上にすると
複数スレッドが同時に同じ CREATE SCHEMA を投げ、片方が
「データベースに 'analytics' という名前のオブジェクトが既に存在します」で落ちる。
PostgreSQL の CREATE SCHEMA IF NOT EXISTS のような安全な冪等構文が
T-SQL には無いため、あらかじめ作っておくのが最も確実な回避策。

dbt_project.yml の +schema 設定（analytics を接頭辞にした派生スキーマ）と
snapshots / dbt_utils のテスト用スキーマを網羅している。
*/

USE dbt_demo;
GO

DECLARE @schemas TABLE (name SYSNAME);
INSERT INTO @schemas (name) VALUES
    (N'analytics'),
    (N'analytics_staging'),
    (N'analytics_marts_core'),
    (N'analytics_marts_sales'),
    (N'analytics_marts_marketing'),
    (N'analytics_marts_operations'),
    (N'analytics_snapshots'),
    (N'analytics_dbt_test__audit');

DECLARE @name SYSNAME;
DECLARE schema_cursor CURSOR LOCAL FAST_FORWARD FOR SELECT name FROM @schemas;
OPEN schema_cursor;
FETCH NEXT FROM schema_cursor INTO @name;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF SCHEMA_ID(@name) IS NULL
    BEGIN
        -- EXEC() は式を直接受け取れない（関数呼び出しを含む連結は構文エラーになる）。
        -- 一度変数に組み立ててから渡す。
        DECLARE @sql NVARCHAR(200) = N'CREATE SCHEMA ' + QUOTENAME(@name);
        EXEC sp_executesql @sql;
    END;
    FETCH NEXT FROM schema_cursor INTO @name;
END;
CLOSE schema_cursor;
DEALLOCATE schema_cursor;
GO
