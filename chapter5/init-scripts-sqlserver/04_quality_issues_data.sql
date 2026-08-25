-- このファイルは tools/pg_to_tsql_data.py が
-- PostgreSQL 版 init-scripts の同名ファイルから自動生成したものです。
-- 手で編集せず、元ファイルを直してから再生成してください。

/*
データ品質問題のサンプルデータ追加投入
異常検知やデータ品質テストのデモンストレーション用

このファイルで投入するデータは、どの行が問題かを名前から判別できないようにしている。
ZakkaMall の商品・顧客として自然な名前を使い、問題の所在は SQL コメントにのみ残す。
読者はテスト結果から問題行を突き止める流れになる。

02_master_data.sql / 03_transaction_data.sql と同様、マスタを投入してから
トランザクションを投入する。ID は以下の順で採番される。
  customer : 02 で 10 件投入済みのため 11 から
  product  : 02 で 15 件投入済みのため 16 から
  order    : 03 で 12 件投入済みのため 13 から
*/

USE dbt_demo;
GO

-- customer: 2 行
SET IDENTITY_INSERT zakka_mall.[customer] ON;
GO
DECLARE @base_customer BIGINT = (SELECT ISNULL(MAX([customer_id]), 0) FROM zakka_mall.[customer]);
INSERT INTO zakka_mall.[customer] ([customer_id], [customer_name], [email], [phone], [registration_date], [status], [birth_date], [created_at], [updated_at]) VALUES
(@base_customer + 1, N'中村健太', N'nakamura@example.com', N'090-0000-0001', CAST((DATEADD(year, -3, CAST(SYSDATETIME() AS DATE))) AS DATE), N'active', N'1980-01-01',
    DATEADD(day, -10, SYSDATETIMEOFFSET()), DATEADD(day, -10, SYSDATETIMEOFFSET())),
(@base_customer + 2, N'小林美咲', N'kobayashi@example.com', N'090-0000-0002', DATEADD(day, 31, CAST((DATEADD(year, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'active', N'1985-02-01',
    DATEADD(day, -15, SYSDATETIMEOFFSET()), DATEADD(day, -15, SYSDATETIMEOFFSET()));
GO
SET IDENTITY_INSERT zakka_mall.[customer] OFF;
GO

-- customer: 3 行
SET IDENTITY_INSERT zakka_mall.[customer] ON;
GO
DECLARE @base_customer BIGINT = (SELECT ISNULL(MAX([customer_id]), 0) FROM zakka_mall.[customer]);
INSERT INTO zakka_mall.[customer] ([customer_id], [customer_name], [email], [phone], [registration_date], [status], [birth_date]) VALUES
(@base_customer + 1, N'松本大輔', N'matsumoto@example.com', N'090-1111-1111', CAST((DATEADD(month, -11, CAST(SYSDATETIME() AS DATE))) AS DATE), N'active', N'1990-01-01'),
(@base_customer + 2, N'松本大輔', N'matsumoto.d@example.com', N'090-1111-1112', DATEADD(day, 1, CAST((DATEADD(month, -11, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'active', N'1990-01-01'),
(@base_customer + 3, N'井上あかり', N'inoue@example.com', N'090-2222-2222', DATEADD(day, 2, CAST((DATEADD(month, -11, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'active', N'1991-02-02');
GO
SET IDENTITY_INSERT zakka_mall.[customer] OFF;
GO

-- product: 5 行
SET IDENTITY_INSERT zakka_mall.[product] ON;
GO
DECLARE @base_product BIGINT = (SELECT ISNULL(MAX([product_id]), 0) FROM zakka_mall.[product]);
INSERT INTO zakka_mall.[product] ([product_id], [product_name], [category_id], [price], [cost], [stock_quantity], [is_active]) VALUES
(@base_product + 1, N'コンパクトソファ 2人掛け', 5, 10000.00, null, 10, 1),
(@base_product + 2, N'サイドテーブル 円形', 6, 15000.00, null, 15, 1),
(@base_product + 3, N'ダイニングチェア 布張り', 7, 20000.00, null, 20, 1),
(@base_product + 4, N'鋳物ホーロー鍋 20cm', 8, 25000.00, null, 25, 1),
(@base_product + 5, N'マグカップ 陶器 2個組', 9, 30000.00, null, 30, 1);
GO
SET IDENTITY_INSERT zakka_mall.[product] OFF;
GO

-- product: 3 行
SET IDENTITY_INSERT zakka_mall.[product] ON;
GO
DECLARE @base_product BIGINT = (SELECT ISNULL(MAX([product_id]), 0) FROM zakka_mall.[product]);
INSERT INTO zakka_mall.[product] ([product_id], [product_name], [category_id], [price], [cost], [stock_quantity], [is_active]) VALUES
(@base_product + 1, N'カウチソファ レザー 3人掛け', 5, 9999999.99, 5000000.00, 1, 1),
(@base_product + 2, N'折りたたみテーブル 木製', 6, 1000.00, 500.00, 999999, 1),
(@base_product + 3, N'スツール 丸型', 7, 100.00, 10000.00, 10, 1);
GO
SET IDENTITY_INSERT zakka_mall.[product] OFF;
GO

-- order_header: 22 行
SET IDENTITY_INSERT zakka_mall.[order_header] ON;
GO
DECLARE @base_order_header BIGINT = (SELECT ISNULL(MAX([order_id]), 0) FROM zakka_mall.[order_header]);
INSERT INTO zakka_mall.[order_header] ([order_id], [customer_id], [order_date], [order_status], [total_amount], [shipping_fee], [tax_amount], [created_at], [updated_at]) VALUES
(@base_order_header + 1, 1, CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 12000.00, 400.00, 1200.00,
    DATEADD(second, 37800, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 37800, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 2, 3, CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 8500.00, 300.00, 850.00,
    DATEADD(second, 56700, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 56700, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 3, 2, CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 15000.00, 500.00, 1500.00,
    DATEADD(second, 40800, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 40800, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 4, 5, CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 9800.00, 350.00, 980.00,
    DATEADD(second, 58200, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 58200, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 5, 6, CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 11200.00, 400.00, 1120.00,
    DATEADD(second, 35700, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 35700, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 6, 8, CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 13500.00, 450.00, 1350.00,
    DATEADD(second, 50700, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 50700, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 7, 1, CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 16800.00, 500.00, 1680.00,
    DATEADD(second, 47700, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 47700, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 8, 10, CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 7200.00, 250.00, 720.00,
    DATEADD(second, 13200, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 13200, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 9, 3, CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 10500.00, 350.00, 1050.00,
    DATEADD(second, 39000, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 39000, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 10, 11, CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 14200.00, 450.00, 1420.00,
    DATEADD(second, 62700, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 62700, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 11, 2, CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 12800.00, 400.00, 1280.00,
    DATEADD(second, 45300, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 45300, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 12, 12, CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 9100.00, 300.00, 910.00,
    DATEADD(second, 39600, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 39600, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 13, 5, CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 13200.00, 450.00, 1320.00,
    DATEADD(second, 51600, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 51600, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 14, 13, CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 11500.00, 400.00, 1150.00,
    DATEADD(second, 17400, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 17400, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 15, 1, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 150000.00, 2000.00, 15000.00,
    DATEADD(second, 36600, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 36600, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 16, 2, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 180000.00, 2500.00, 18000.00,
    DATEADD(second, 42300, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 42300, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 17, 3, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 165000.00, 2100.00, 16500.00,
    DATEADD(second, 55800, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 55800, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 18, 6, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 175000.00, 2200.00, 17500.00,
    DATEADD(second, 60900, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 60900, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 19, 1, CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 190000.00, 2800.00, 19000.00,
    DATEADD(second, 34500, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 34500, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 20, 2, CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 210000.00, 3200.00, 21000.00,
    DATEADD(second, 49800, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 49800, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 21, 8, CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 195000.00, 2900.00, 19500.00,
    DATEADD(second, 65100, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 65100, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 22, 3, CAST(SYSDATETIME() AS DATE), N'processing', 18500.00, 550.00, 1850.00,
    DATEADD(minute, -30, DATEADD(hour, -2, SYSDATETIMEOFFSET())), DATEADD(minute, -30, DATEADD(hour, -2, SYSDATETIMEOFFSET())));
GO
SET IDENTITY_INSERT zakka_mall.[order_header] OFF;
GO

-- order_detail: 20 行
SET IDENTITY_INSERT zakka_mall.[order_detail] ON;
GO
DECLARE @base_order_detail BIGINT = (SELECT ISNULL(MAX([order_detail_id]), 0) FROM zakka_mall.[order_detail]);
INSERT INTO zakka_mall.[order_detail] ([order_detail_id], [order_id], [product_id], [quantity], [unit_price], [line_total], [created_at]) VALUES
(@base_order_detail + 1, 13, 1, 1, 12000.00, 12000.00, DATEADD(second, 37800, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 2, 14, 5, 1, 8500.00, 8500.00, DATEADD(second, 56700, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 3, 15, 2, 1, 15000.00, 15000.00, DATEADD(second, 40800, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 4, 16, 8, 2, 4900.00, 9800.00, DATEADD(second, 58200, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 5, 17, 3, 1, 11200.00, 11200.00, DATEADD(second, 35700, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 6, 18, 4, 1, 13500.00, 13500.00, DATEADD(second, 50700, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 7, 19, 16, 1, 16800.00, 16800.00, DATEADD(second, 47700, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 8, 20, 12, 6, 1200.00, 7200.00, DATEADD(second, 13200, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 9, 21, 9, 3, 3500.00, 10500.00, DATEADD(second, 39000, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 10, 22, 17, 1, 14200.00, 14200.00, DATEADD(second, 62700, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 11, 23, 18, 1, 12800.00, 12800.00, DATEADD(second, 45300, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 12, 25, 19, 1, 13200.00, 13200.00, DATEADD(second, 51600, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 13, 26, 20, 1, 11500.00, 11500.00, DATEADD(second, 17400, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 14, 27, 21, 1, 150000.00, 150000.00, DATEADD(second, 36600, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 15, 28, 1, 2, 90000.00, 180000.00, DATEADD(second, 42300, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 16, 29, 2, 1, 165000.00, 165000.00, DATEADD(second, 55800, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 17, 31, 3, 1, 190000.00, 190000.00, DATEADD(second, 34500, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 18, 32, 22, 1, 210000.00, 210000.00, DATEADD(second, 49800, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 19, 33, 23, 1, 195000.00, 195000.00, DATEADD(second, 65100, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 20, 13, 6, 1, 2800.00, 2800.00, DATEADD(minute, -30, DATEADD(hour, -2, SYSDATETIMEOFFSET())));
GO
SET IDENTITY_INSERT zakka_mall.[order_detail] OFF;
GO

-- payment: 19 行
SET IDENTITY_INSERT zakka_mall.[payment] ON;
GO
DECLARE @base_payment BIGINT = (SELECT ISNULL(MAX([payment_id]), 0) FROM zakka_mall.[payment]);
INSERT INTO zakka_mall.[payment] ([payment_id], [order_id], [payment_date], [payment_amount], [payment_status], [payment_method], [created_at], [updated_at]) VALUES
(@base_payment + 1, 13, CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE), 12000.00, N'completed', N'credit_card',
    DATEADD(second, 38100, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 38100, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 2, 14, CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE), 8500.00, N'completed', N'digital_wallet',
    DATEADD(second, 57000, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 57000, CAST(CAST((DATEADD(day, -16, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 3, 15, CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE), 15000.00, N'completed', N'credit_card',
    DATEADD(second, 41100, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 41100, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 4, 16, CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE), 9800.00, N'completed', N'bank_transfer',
    DATEADD(second, 58500, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 58500, CAST(CAST((DATEADD(day, -14, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 5, 17, CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE), 11200.00, N'completed', N'credit_card',
    DATEADD(second, 36000, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 36000, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 6, 18, CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE), 13500.00, N'completed', N'digital_wallet',
    DATEADD(second, 51000, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 51000, CAST(CAST((DATEADD(day, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 7, 19, CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE), 16800.00, N'completed', N'credit_card',
    DATEADD(second, 48000, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 48000, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 8, 20, CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE), 7200.00, N'completed', N'cash_on_delivery',
    DATEADD(second, 13500, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 13500, CAST(CAST((DATEADD(day, -10, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 9, 21, CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE), 10500.00, N'completed', N'credit_card',
    DATEADD(second, 39300, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 39300, CAST(CAST((DATEADD(day, -8, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 10, 23, CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE), 12800.00, N'completed', N'credit_card',
    DATEADD(second, 45600, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 45600, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 11, 24, CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE), 9100.00, N'completed', N'digital_wallet',
    DATEADD(second, 39900, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 39900, CAST(CAST((DATEADD(day, -6, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 12, 25, CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE), 13200.00, N'completed', N'credit_card',
    DATEADD(second, 51900, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 51900, CAST(CAST((DATEADD(day, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 13, 27, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), 150000.00, N'completed', N'bank_transfer',
    DATEADD(second, 36900, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 36900, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 14, 28, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), 180000.00, N'completed', N'credit_card',
    DATEADD(second, 42600, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 42600, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 15, 29, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), 165000.00, N'completed', N'bank_transfer',
    DATEADD(second, 56100, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 56100, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 16, 30, CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), 175000.00, N'completed', N'credit_card',
    DATEADD(second, 61200, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 61200, CAST(CAST((DATEADD(day, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 17, 31, CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE), 190000.00, N'completed', N'credit_card',
    DATEADD(second, 34800, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 34800, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 18, 32, CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE), 210000.00, N'completed', N'bank_transfer',
    DATEADD(second, 50100, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 50100, CAST(CAST((DATEADD(day, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 19, 34, CAST(SYSDATETIME() AS DATE), 18500.00, N'pending', N'credit_card',
    DATEADD(minute, -30, DATEADD(hour, -4, SYSDATETIMEOFFSET())), DATEADD(minute, -30, DATEADD(hour, -4, SYSDATETIMEOFFSET())));
GO
SET IDENTITY_INSERT zakka_mall.[payment] OFF;
GO

