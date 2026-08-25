-- 計算列 PERSISTED / フィルター選択されたインデックスの作成に必要。
-- sqlcmd の既定は QUOTED_IDENTIFIER OFF のため、ファイル側でも明示しておく。
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/*
EC サイト「ZakkaMall」OLTP データベース - 第5章データ品質管理用（SQL Server 版）

PostgreSQL 版 init-scripts/01_ddl.sql の T-SQL 移植。
第4章と違い ENUM / LTREE / JSONB / トリガーは使われていないため、
読み替えは型と部分インデックスに限られる。

  PostgreSQL                          SQL Server
  ----------------------------------  --------------------------------------------
  BIGINT GENERATED ALWAYS AS IDENTITY BIGINT IDENTITY(1,1)
  TIMESTAMPTZ / NOW()                 DATETIMEOFFSET(6) / SYSDATETIMEOFFSET()
  DATE DEFAULT CURRENT_DATE           DATE DEFAULT CAST(SYSDATETIME() AS DATE)
  BOOLEAN                             BIT
  VARCHAR(n)                          NVARCHAR(n)  ※日本語のため N 付きリテラルと対
  部分インデックス                    フィルター選択されたインデックス
*/

USE dbt_demo;
GO

IF SCHEMA_ID(N'zakka_mall') IS NULL
    EXEC(N'CREATE SCHEMA zakka_mall');
GO

-- 顧客テーブル
CREATE TABLE zakka_mall.customer (
    customer_id BIGINT IDENTITY(1,1) NOT NULL,
    customer_name NVARCHAR(100) NOT NULL,
    email NVARCHAR(255) NOT NULL,
    phone NVARCHAR(20) NULL,
    registration_date DATE NOT NULL CONSTRAINT df_customer_regdate DEFAULT CAST(SYSDATETIME() AS DATE),
    status NVARCHAR(20) NOT NULL CONSTRAINT df_customer_status DEFAULT N'active',
    birth_date DATE NULL,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_customer_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_customer_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_customer PRIMARY KEY (customer_id),
    CONSTRAINT uq_customer_email UNIQUE (email)
);
GO

-- 商品カテゴリテーブル
CREATE TABLE zakka_mall.product_category (
    category_id BIGINT IDENTITY(1,1) NOT NULL,
    category_name NVARCHAR(100) NOT NULL,
    parent_category_id BIGINT NULL,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_category_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_category_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_product_category PRIMARY KEY (category_id),
    CONSTRAINT fk_product_category_parent FOREIGN KEY (parent_category_id)
        REFERENCES zakka_mall.product_category (category_id)
);
GO

-- 商品テーブル
CREATE TABLE zakka_mall.product (
    product_id BIGINT IDENTITY(1,1) NOT NULL,
    product_name NVARCHAR(200) NOT NULL,
    category_id BIGINT NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    cost DECIMAL(10,2) NULL,
    stock_quantity INT NOT NULL CONSTRAINT df_product_stock DEFAULT 0,
    is_active BIT NOT NULL CONSTRAINT df_product_active DEFAULT 1,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_product_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_product_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_product PRIMARY KEY (product_id),
    CONSTRAINT fk_product_category FOREIGN KEY (category_id)
        REFERENCES zakka_mall.product_category (category_id)
);
GO

-- 注文テーブル
CREATE TABLE zakka_mall.order_header (
    order_id BIGINT IDENTITY(1,1) NOT NULL,
    customer_id BIGINT NOT NULL,
    order_date DATE NOT NULL CONSTRAINT df_order_date DEFAULT CAST(SYSDATETIME() AS DATE),
    order_status NVARCHAR(20) NOT NULL CONSTRAINT df_order_status DEFAULT N'pending',
    total_amount DECIMAL(12,2) NOT NULL,
    shipping_fee DECIMAL(8,2) NULL CONSTRAINT df_order_shipping DEFAULT 0,
    tax_amount DECIMAL(10,2) NULL CONSTRAINT df_order_tax DEFAULT 0,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_order_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_order_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_order_header PRIMARY KEY (order_id),
    CONSTRAINT fk_order_header_customer FOREIGN KEY (customer_id)
        REFERENCES zakka_mall.customer (customer_id)
);
GO

-- 注文明細テーブル
CREATE TABLE zakka_mall.order_detail (
    order_detail_id BIGINT IDENTITY(1,1) NOT NULL,
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    line_total DECIMAL(12,2) NOT NULL,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_order_detail_created DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_order_detail PRIMARY KEY (order_detail_id),
    CONSTRAINT fk_order_detail_order FOREIGN KEY (order_id)
        REFERENCES zakka_mall.order_header (order_id),
    CONSTRAINT fk_order_detail_product FOREIGN KEY (product_id)
        REFERENCES zakka_mall.product (product_id)
);
GO

-- 支払いテーブル
CREATE TABLE zakka_mall.payment (
    payment_id BIGINT IDENTITY(1,1) NOT NULL,
    order_id BIGINT NOT NULL,
    payment_date DATE NULL,
    payment_amount DECIMAL(12,2) NOT NULL,
    payment_status NVARCHAR(20) NOT NULL CONSTRAINT df_payment_status DEFAULT N'pending',
    payment_method NVARCHAR(50) NULL,
    created_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_payment_created DEFAULT SYSDATETIMEOFFSET(),
    updated_at DATETIMEOFFSET(6) NOT NULL CONSTRAINT df_payment_updated DEFAULT SYSDATETIMEOFFSET(),
    CONSTRAINT pk_payment PRIMARY KEY (payment_id),
    CONSTRAINT fk_payment_order FOREIGN KEY (order_id)
        REFERENCES zakka_mall.order_header (order_id)
);
GO

-- インデックス作成
CREATE INDEX idx_customer_email ON zakka_mall.customer (email);
CREATE INDEX idx_customer_status ON zakka_mall.customer (status);
CREATE INDEX idx_customer_registration_date ON zakka_mall.customer (registration_date);
CREATE INDEX idx_product_category ON zakka_mall.product (category_id);
CREATE INDEX idx_product_active ON zakka_mall.product (is_active);
CREATE INDEX idx_order_detail_order ON zakka_mall.order_detail (order_id);
CREATE INDEX idx_order_detail_product ON zakka_mall.order_detail (product_id);
CREATE INDEX idx_payment_order ON zakka_mall.payment (order_id);
GO

-- 複合インデックス
-- アクティブな顧客の状態と登録日での効率的な検索用
-- PostgreSQL の部分インデックスは T-SQL のフィルター選択されたインデックスに対応する。
CREATE INDEX idx_customer_status_date ON zakka_mall.customer (status, registration_date)
    WHERE status = N'active';
GO

-- 注文の顧客別・状態別検索用（データ品質チェックで頻用）
CREATE INDEX idx_order_customer_status ON zakka_mall.order_header (customer_id, order_status);
GO

-- 注文日と状態での範囲検索用（時系列分析用）
CREATE INDEX idx_order_date_status ON zakka_mall.order_header (order_date, order_status);
GO

-- 支払い状態別の効率的な検索用
CREATE INDEX idx_payment_status ON zakka_mall.payment (payment_status)
    WHERE payment_status IN (N'pending', N'failed');
GO
