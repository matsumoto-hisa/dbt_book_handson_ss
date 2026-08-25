-- 計算列 PERSISTED / フィルター選択されたインデックスの作成に必要。
-- sqlcmd の既定は QUOTED_IDENTIFIER OFF のため、ファイル側でも明示しておく。
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/*
EC サイト「ZakkaMall」OLTP データベース（SQL Server 版）

PostgreSQL 版 init-scripts/01_ddl.sql の T-SQL 移植。
主な読み替えは以下のとおり。

  PostgreSQL                          SQL Server
  ----------------------------------  --------------------------------------------
  CREATE TYPE ... AS ENUM             NVARCHAR + CHECK (col IN (...))
  BIGINT GENERATED ALWAYS AS IDENTITY BIGINT IDENTITY(1,1)
  TIMESTAMPTZ / NOW()                 DATETIMEOFFSET(6) / SYSDATETIMEOFFSET()
  DATE DEFAULT CURRENT_DATE           DATE DEFAULT CAST(SYSDATETIME() AS DATE)
  UUID / gen_random_uuid()            UNIQUEIDENTIFIER / NEWID()
  BOOLEAN                             BIT
  NUMERIC(10,2)                       DECIMAL(10,2)
  TEXT / VARCHAR                      NVARCHAR(MAX) / NVARCHAR(n)  ※日本語のため N 付き
  JSONB                               NVARCHAR(MAX) + CHECK (ISJSON(col) = 1)
  LTREE                               NVARCHAR(400)（'.' 区切りのパス文字列）
  GENERATED ALWAYS AS (...) STORED    AS (...) PERSISTED（計算列）
  BEFORE 行トリガー                   AFTER トリガー + UPDATE（T-SQL に BEFORE は無い）
  部分インデックス                    フィルター選択されたインデックス（構文はほぼ同じ）

注意: 文字列カラムはすべて NVARCHAR、文字列リテラルはすべて N'...' で統一している。
      これを崩すと日本語が照合順序次第で '?' に化ける。
*/

USE dbt_demo;
GO

IF SCHEMA_ID(N'zakka_mall') IS NULL
    EXEC(N'CREATE SCHEMA zakka_mall');
GO

-- ============================================================
-- テーブル作成
-- ============================================================

CREATE TABLE zakka_mall.customer (
    customer_id BIGINT IDENTITY(1,1) NOT NULL,
    customer_name NVARCHAR(100) NOT NULL,
    email NVARCHAR(255) NOT NULL,
    phone NVARCHAR(20) NULL,
    registration_date DATE NOT NULL CONSTRAINT df_customer_regdate DEFAULT CAST(SYSDATETIME() AS DATE),
    status NVARCHAR(20) NOT NULL CONSTRAINT df_customer_status DEFAULT N'active',
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_customer_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_customer_updated DEFAULT SYSDATETIMEOFFSET(),
    external_id UNIQUEIDENTIFIER NULL CONSTRAINT df_customer_extid DEFAULT NEWID(),
    CONSTRAINT pk_customer PRIMARY KEY (customer_id),
    CONSTRAINT uq_customer_email UNIQUE (email),
    CONSTRAINT ck_customer_status CHECK (status IN (N'active', N'inactive', N'suspended'))
);
GO

CREATE TABLE zakka_mall.customer_address (
    address_id BIGINT IDENTITY(1,1) NOT NULL,
    customer_id BIGINT NOT NULL,
    address_type NVARCHAR(20) NOT NULL,
    postal_code NVARCHAR(10) NOT NULL,
    prefecture NVARCHAR(20) NOT NULL,
    city NVARCHAR(50) NOT NULL,
    address_line1 NVARCHAR(100) NOT NULL,
    address_line2 NVARCHAR(100) NULL,
    is_default BIT NOT NULL CONSTRAINT df_addr_isdefault DEFAULT 0,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_addr_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_addr_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_customer_address PRIMARY KEY (address_id),
    CONSTRAINT ck_addr_type CHECK (address_type IN (N'shipping', N'billing', N'both')),
    CONSTRAINT fk_customer_address_customer FOREIGN KEY (customer_id)
        REFERENCES zakka_mall.customer (customer_id)
);
GO

CREATE TABLE zakka_mall.category (
    category_id BIGINT IDENTITY(1,1) NOT NULL,
    category_name NVARCHAR(100) NOT NULL,
    category_code NVARCHAR(20) NOT NULL,
    parent_category_id BIGINT NULL,
    description NVARCHAR(MAX) NULL,
    is_active BIT NOT NULL CONSTRAINT df_category_isactive DEFAULT 1,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_category_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_category_updated DEFAULT SYSDATETIMEOFFSET(),
    -- PostgreSQL の LTREE 相当。'.' 区切りで category_code を連結した階層パス。
    category_path NVARCHAR(400) NULL,
    CONSTRAINT pk_category PRIMARY KEY (category_id),
    CONSTRAINT uq_category_code UNIQUE (category_code),
    CONSTRAINT fk_category_parent FOREIGN KEY (parent_category_id)
        REFERENCES zakka_mall.category (category_id)
);
GO

CREATE TABLE zakka_mall.supplier (
    supplier_id BIGINT IDENTITY(1,1) NOT NULL,
    supplier_name NVARCHAR(100) NOT NULL,
    supplier_code NVARCHAR(20) NOT NULL,
    contact_email NVARCHAR(255) NULL,
    contact_phone NVARCHAR(20) NULL,
    address NVARCHAR(MAX) NULL,
    status NVARCHAR(20) NOT NULL CONSTRAINT df_supplier_status DEFAULT N'active',
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_supplier_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_supplier_updated DEFAULT SYSDATETIMEOFFSET(),
    contact_details NVARCHAR(MAX) NULL,
    CONSTRAINT pk_supplier PRIMARY KEY (supplier_id),
    CONSTRAINT uq_supplier_code UNIQUE (supplier_code),
    CONSTRAINT ck_supplier_status CHECK (status IN (N'active', N'inactive', N'pending')),
    CONSTRAINT ck_supplier_contact_details_json CHECK (contact_details IS NULL OR ISJSON(contact_details) = 1)
);
GO

CREATE TABLE zakka_mall.product (
    product_id BIGINT IDENTITY(1,1) NOT NULL,
    product_name NVARCHAR(200) NOT NULL,
    product_code NVARCHAR(50) NOT NULL,
    sku NVARCHAR(50) NOT NULL,
    category_id BIGINT NOT NULL,
    supplier_id BIGINT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    description NVARCHAR(MAX) NULL,
    status NVARCHAR(20) NOT NULL CONSTRAINT df_product_status DEFAULT N'active',
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_product_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_product_updated DEFAULT SYSDATETIMEOFFSET(),
    specifications NVARCHAR(MAX) NULL,
    CONSTRAINT pk_product PRIMARY KEY (product_id),
    CONSTRAINT uq_product_code UNIQUE (product_code),
    CONSTRAINT uq_product_sku UNIQUE (sku),
    CONSTRAINT ck_product_unit_price CHECK (unit_price >= 0),
    CONSTRAINT ck_product_status CHECK (status IN (N'active', N'inactive', N'discontinued')),
    CONSTRAINT ck_product_specifications_json CHECK (specifications IS NULL OR ISJSON(specifications) = 1),
    CONSTRAINT fk_product_category FOREIGN KEY (category_id) REFERENCES zakka_mall.category (category_id),
    CONSTRAINT fk_product_supplier FOREIGN KEY (supplier_id) REFERENCES zakka_mall.supplier (supplier_id)
);
GO

CREATE TABLE zakka_mall.inventory (
    inventory_id BIGINT IDENTITY(1,1) NOT NULL,
    product_id BIGINT NOT NULL,
    quantity_on_hand INT NOT NULL CONSTRAINT df_inv_onhand DEFAULT 0,
    quantity_reserved INT NOT NULL CONSTRAINT df_inv_reserved DEFAULT 0,
    reorder_level INT NOT NULL CONSTRAINT df_inv_reorder_level DEFAULT 0,
    reorder_quantity INT NOT NULL CONSTRAINT df_inv_reorder_qty DEFAULT 0,
    last_updated DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_inv_last_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_inventory PRIMARY KEY (inventory_id),
    CONSTRAINT uq_inventory_product UNIQUE (product_id),
    CONSTRAINT ck_inv_onhand CHECK (quantity_on_hand >= 0),
    CONSTRAINT ck_inv_reserved CHECK (quantity_reserved >= 0),
    CONSTRAINT ck_inv_reorder_level CHECK (reorder_level >= 0),
    CONSTRAINT ck_inv_reorder_qty CHECK (reorder_quantity >= 0),
    CONSTRAINT ck_inventory_quantities CHECK (quantity_on_hand >= quantity_reserved),
    CONSTRAINT fk_inventory_product FOREIGN KEY (product_id) REFERENCES zakka_mall.product (product_id)
);
GO

-- PostgreSQL 版では予約語のため "order" とクォートしていた。T-SQL では [order]。
CREATE TABLE zakka_mall.[order] (
    order_id BIGINT IDENTITY(1,1) NOT NULL,
    customer_id BIGINT NOT NULL,
    -- PostgreSQL 版は BEFORE INSERT トリガーで order_number を採番していたが、
    -- T-SQL に BEFORE トリガーは無く、AFTER トリガーでは NOT NULL 制約に間に合わない。
    -- そこで INSERT 時は一意なプレースホルダを既定値として入れておき、
    -- AFTER INSERT トリガーが 'ORD-yyyyMMdd-000123' 形式へ書き換える。
    -- これで NOT NULL と UNIQUE を緩めずに、PostgreSQL 版と同じ採番結果が得られる。
    order_number NVARCHAR(50) NOT NULL
        CONSTRAINT df_order_number DEFAULT (CONCAT(N'PENDING-', CONVERT(NVARCHAR(36), NEWID()))),
    order_date DATE NOT NULL CONSTRAINT df_order_date DEFAULT CAST(SYSDATETIME() AS DATE),
    order_status NVARCHAR(20) NOT NULL CONSTRAINT df_order_status DEFAULT N'pending',
    subtotal DECIMAL(10,2) NOT NULL,
    tax_amount DECIMAL(10,2) NOT NULL,
    shipping_fee DECIMAL(10,2) NOT NULL,
    -- PostgreSQL の GENERATED ALWAYS AS (...) STORED 相当。
    -- staging モデルはこの物理的な保証を前提に整合性検証を省いているため、
    -- 素の列に置き換えてはならない。
    total_amount AS (subtotal + tax_amount + shipping_fee) PERSISTED,
    shipping_address_id BIGINT NOT NULL,
    billing_address_id BIGINT NOT NULL,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_order_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_order_updated DEFAULT SYSDATETIMEOFFSET(),
    order_metadata NVARCHAR(MAX) NULL,
    CONSTRAINT pk_order PRIMARY KEY (order_id),
    CONSTRAINT uq_order_number UNIQUE (order_number),
    CONSTRAINT ck_order_subtotal CHECK (subtotal >= 0),
    CONSTRAINT ck_order_tax CHECK (tax_amount >= 0),
    CONSTRAINT ck_order_shipping CHECK (shipping_fee >= 0),
    CONSTRAINT ck_order_status CHECK (order_status IN (N'pending', N'processing', N'shipped', N'delivered', N'cancelled', N'refunded')),
    CONSTRAINT ck_order_metadata_json CHECK (order_metadata IS NULL OR ISJSON(order_metadata) = 1),
    CONSTRAINT fk_order_customer FOREIGN KEY (customer_id) REFERENCES zakka_mall.customer (customer_id),
    CONSTRAINT fk_order_shipping_address FOREIGN KEY (shipping_address_id) REFERENCES zakka_mall.customer_address (address_id),
    CONSTRAINT fk_order_billing_address FOREIGN KEY (billing_address_id) REFERENCES zakka_mall.customer_address (address_id)
);
GO

CREATE TABLE zakka_mall.order_item (
    order_item_id BIGINT IDENTITY(1,1) NOT NULL,
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    -- GENERATED ALWAYS AS (quantity * unit_price) STORED 相当
    line_total AS (quantity * unit_price) PERSISTED,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_oi_created DEFAULT SYSDATETIMEOFFSET(),
    item_metadata NVARCHAR(MAX) NULL,
    CONSTRAINT pk_order_item PRIMARY KEY (order_item_id),
    CONSTRAINT ck_oi_quantity CHECK (quantity > 0),
    CONSTRAINT ck_oi_unit_price CHECK (unit_price >= 0),
    CONSTRAINT ck_oi_metadata_json CHECK (item_metadata IS NULL OR ISJSON(item_metadata) = 1),
    CONSTRAINT fk_order_item_order FOREIGN KEY (order_id) REFERENCES zakka_mall.[order] (order_id),
    CONSTRAINT fk_order_item_product FOREIGN KEY (product_id) REFERENCES zakka_mall.product (product_id)
);
GO

CREATE TABLE zakka_mall.payment (
    payment_id BIGINT IDENTITY(1,1) NOT NULL,
    order_id BIGINT NOT NULL,
    payment_method NVARCHAR(30) NOT NULL,
    payment_status NVARCHAR(20) NOT NULL CONSTRAINT df_payment_status DEFAULT N'pending',
    payment_amount DECIMAL(10,2) NOT NULL,
    payment_date DATE NULL,
    transaction_id NVARCHAR(100) NULL,
    gateway_response NVARCHAR(MAX) NULL,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_payment_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_payment_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_payment PRIMARY KEY (payment_id),
    CONSTRAINT ck_payment_amount CHECK (payment_amount >= 0),
    CONSTRAINT ck_payment_method CHECK (payment_method IN (N'credit_card', N'bank_transfer', N'cash_on_delivery', N'digital_wallet')),
    CONSTRAINT ck_payment_status CHECK (payment_status IN (N'pending', N'completed', N'failed', N'refunded')),
    CONSTRAINT ck_payment_gateway_json CHECK (gateway_response IS NULL OR ISJSON(gateway_response) = 1),
    CONSTRAINT fk_payment_order FOREIGN KEY (order_id) REFERENCES zakka_mall.[order] (order_id)
);
GO

CREATE TABLE zakka_mall.shipment (
    shipment_id BIGINT IDENTITY(1,1) NOT NULL,
    order_id BIGINT NOT NULL,
    tracking_number NVARCHAR(100) NULL,
    carrier NVARCHAR(50) NULL,
    shipment_status NVARCHAR(20) NOT NULL CONSTRAINT df_shipment_status DEFAULT N'preparing',
    shipped_date DATE NULL,
    estimated_delivery_date DATE NULL,
    actual_delivery_date DATE NULL,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_shipment_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_shipment_updated DEFAULT SYSDATETIMEOFFSET(),
    tracking_details NVARCHAR(MAX) NULL,
    CONSTRAINT pk_shipment PRIMARY KEY (shipment_id),
    CONSTRAINT ck_shipment_status CHECK (shipment_status IN (N'preparing', N'shipped', N'in_transit', N'delivered', N'returned')),
    CONSTRAINT ck_shipment_tracking_json CHECK (tracking_details IS NULL OR ISJSON(tracking_details) = 1),
    CONSTRAINT ck_shipment_dates CHECK (
        (shipped_date IS NULL OR estimated_delivery_date IS NULL OR shipped_date <= estimated_delivery_date)
        AND (shipped_date IS NULL OR actual_delivery_date IS NULL OR shipped_date <= actual_delivery_date)
    ),
    CONSTRAINT fk_shipment_order FOREIGN KEY (order_id) REFERENCES zakka_mall.[order] (order_id)
);
GO

-- ============================================================
-- インデックス
-- ============================================================

CREATE INDEX idx_customer_email ON zakka_mall.customer (email);
CREATE INDEX idx_customer_address_customer_id ON zakka_mall.customer_address (customer_id);
CREATE INDEX idx_customer_address_postal_code ON zakka_mall.customer_address (postal_code);
CREATE INDEX idx_category_code ON zakka_mall.category (category_code);
CREATE INDEX idx_category_parent ON zakka_mall.category (parent_category_id);
-- PostgreSQL の GIST(ltree) 相当。T-SQL では通常のインデックスで前方一致検索を賄う。
CREATE INDEX idx_category_path ON zakka_mall.category (category_path);
CREATE INDEX idx_supplier_code ON zakka_mall.supplier (supplier_code);
CREATE INDEX idx_product_code ON zakka_mall.product (product_code);
CREATE INDEX idx_product_sku ON zakka_mall.product (sku);
CREATE INDEX idx_product_category ON zakka_mall.product (category_id);
CREATE INDEX idx_product_supplier ON zakka_mall.product (supplier_id);
CREATE INDEX idx_inventory_product ON zakka_mall.inventory (product_id);
CREATE INDEX idx_order_customer ON zakka_mall.[order] (customer_id);
CREATE INDEX idx_order_number ON zakka_mall.[order] (order_number);
CREATE INDEX idx_order_item_order ON zakka_mall.order_item (order_id);
CREATE INDEX idx_order_item_product ON zakka_mall.order_item (product_id);
CREATE INDEX idx_payment_order ON zakka_mall.payment (order_id);
CREATE INDEX idx_payment_method ON zakka_mall.payment (payment_method);
CREATE INDEX idx_payment_transaction_id ON zakka_mall.payment (transaction_id);
CREATE INDEX idx_shipment_order ON zakka_mall.shipment (order_id);
CREATE INDEX idx_shipment_tracking_number ON zakka_mall.shipment (tracking_number);
GO

-- 顧客のデフォルト住所制約（1 人につき 1 件のみ）
-- PostgreSQL の部分インデックスは T-SQL のフィルター選択されたインデックスに対応する。
CREATE UNIQUE INDEX idx_customer_address_unique_default
    ON zakka_mall.customer_address (customer_id)
    WHERE is_default = 1;
GO

-- 在庫の低残検知用
-- PostgreSQL 版は WHERE quantity_on_hand <= reorder_level の部分インデックスだった。
-- T-SQL のフィルター述語は列同士の比較も計算列の参照も許さないため、同じものは作れない。
-- 低残検知に必要な列を含む被覆インデックスで代替する
-- （絞り込みは効かないが、参照する列がインデックスだけで揃うため検索は高速に保てる）。
CREATE INDEX idx_inventory_low_stock
    ON zakka_mall.inventory (product_id)
    INCLUDE (quantity_on_hand, reorder_level);
GO
