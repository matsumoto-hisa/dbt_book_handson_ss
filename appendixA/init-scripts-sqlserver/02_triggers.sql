-- 計算列 PERSISTED / フィルター選択されたインデックスの作成に必要。
-- sqlcmd の既定は QUOTED_IDENTIFIER OFF のため、ファイル側でも明示しておく。
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/*
トリガー（SQL Server 版）

PostgreSQL 版は BEFORE 行トリガーで NEW.* を書き換えていたが、
T-SQL に BEFORE トリガーは存在しない。AFTER トリガーで inserted/deleted 疑似テーブルを
使って対象行を UPDATE する形に置き換える。
*/

USE dbt_demo;
GO

-- ------------------------------------------------------------
-- updated_at の自動更新
-- PostgreSQL 版の update_updated_at_column() トリガー関数に相当。
-- ------------------------------------------------------------

CREATE OR ALTER TRIGGER zakka_mall.trigger_customer_updated_at
ON zakka_mall.customer AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(updated_at)
        UPDATE t SET updated_at = SYSDATETIMEOFFSET()
        FROM zakka_mall.customer AS t
        INNER JOIN inserted AS i ON t.customer_id = i.customer_id;
END;
GO

CREATE OR ALTER TRIGGER zakka_mall.trigger_customer_address_updated_at
ON zakka_mall.customer_address AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(updated_at)
        UPDATE t SET updated_at = SYSDATETIMEOFFSET()
        FROM zakka_mall.customer_address AS t
        INNER JOIN inserted AS i ON t.address_id = i.address_id;
END;
GO

CREATE OR ALTER TRIGGER zakka_mall.trigger_supplier_updated_at
ON zakka_mall.supplier AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(updated_at)
        UPDATE t SET updated_at = SYSDATETIMEOFFSET()
        FROM zakka_mall.supplier AS t
        INNER JOIN inserted AS i ON t.supplier_id = i.supplier_id;
END;
GO

CREATE OR ALTER TRIGGER zakka_mall.trigger_product_updated_at
ON zakka_mall.product AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(updated_at)
        UPDATE t SET updated_at = SYSDATETIMEOFFSET()
        FROM zakka_mall.product AS t
        INNER JOIN inserted AS i ON t.product_id = i.product_id;
END;
GO

CREATE OR ALTER TRIGGER zakka_mall.trigger_order_updated_at
ON zakka_mall.[order] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(updated_at)
        UPDATE t SET updated_at = SYSDATETIMEOFFSET()
        FROM zakka_mall.[order] AS t
        INNER JOIN inserted AS i ON t.order_id = i.order_id;
END;
GO

CREATE OR ALTER TRIGGER zakka_mall.trigger_payment_updated_at
ON zakka_mall.payment AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(updated_at)
        UPDATE t SET updated_at = SYSDATETIMEOFFSET()
        FROM zakka_mall.payment AS t
        INNER JOIN inserted AS i ON t.payment_id = i.payment_id;
END;
GO

CREATE OR ALTER TRIGGER zakka_mall.trigger_shipment_updated_at
ON zakka_mall.shipment AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(updated_at)
        UPDATE t SET updated_at = SYSDATETIMEOFFSET()
        FROM zakka_mall.shipment AS t
        INNER JOIN inserted AS i ON t.shipment_id = i.shipment_id;
END;
GO

CREATE OR ALTER TRIGGER zakka_mall.trigger_inventory_updated
ON zakka_mall.inventory AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(last_updated)
        UPDATE t SET last_updated = SYSDATETIMEOFFSET()
        FROM zakka_mall.inventory AS t
        INNER JOIN inserted AS i ON t.inventory_id = i.inventory_id;
END;
GO

-- ------------------------------------------------------------
-- category_path の自動生成（PostgreSQL 版の LTREE トリガー相当）
--
-- PostgreSQL 版は BEFORE 行トリガーで親のパスを引いて連結していた。
-- T-SQL では AFTER トリガーになるため、親行が同一 INSERT 文の中にある場合でも
-- 正しく解決できるよう、影響を受けた部分木を再帰 CTE でまとめて再計算する。
-- ------------------------------------------------------------
CREATE OR ALTER TRIGGER zakka_mall.trigger_category_path
ON zakka_mall.category AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    -- category_path 自身の更新による再帰発火を防ぐ
    IF TRIGGER_NESTLEVEL(OBJECT_ID(N'zakka_mall.trigger_category_path')) > 1 RETURN;

    WITH tree AS (
        SELECT c.category_id, CAST(c.category_code AS NVARCHAR(400)) AS path
        FROM zakka_mall.category AS c
        WHERE c.parent_category_id IS NULL
        UNION ALL
        SELECT c.category_id, CAST(t.path + N'.' + c.category_code AS NVARCHAR(400))
        FROM zakka_mall.category AS c
        INNER JOIN tree AS t ON c.parent_category_id = t.category_id
    )
    UPDATE c
    SET category_path = t.path
    FROM zakka_mall.category AS c
    INNER JOIN tree AS t ON c.category_id = t.category_id
    WHERE c.category_path IS NULL OR c.category_path <> t.path;
END;
GO

-- ------------------------------------------------------------
-- order_number の自動生成
--
-- PostgreSQL 版は BEFORE INSERT で NEW.order_id を参照していたが、
-- T-SQL では IDENTITY 値が確定するのは INSERT 後なので AFTER INSERT にする。
--
-- order_number は NOT NULL なので、AFTER トリガーが動く時点では
-- 既に何らかの値が入っている必要がある。DDL 側で一意なプレースホルダ
-- 'PENDING-<GUID>' を既定値として入れており、ここではそれを本来の形式に書き換える。
-- 明示的に order_number を指定した INSERT は書き換えの対象にしない。
-- ------------------------------------------------------------
CREATE OR ALTER TRIGGER zakka_mall.trigger_order_number
ON zakka_mall.[order] AFTER INSERT AS
BEGIN
    SET NOCOUNT ON;
    UPDATE o
    SET order_number = N'ORD-'
        + FORMAT(o.order_date, N'yyyyMMdd')
        + N'-'
        + RIGHT(N'000000' + CAST(o.order_id AS NVARCHAR(20)), 6)
    FROM zakka_mall.[order] AS o
    INNER JOIN inserted AS i ON o.order_id = i.order_id
    WHERE i.order_number LIKE N'PENDING-%';
END;
GO
