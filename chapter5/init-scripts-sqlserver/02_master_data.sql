-- このファイルは tools/pg_to_tsql_data.py が
-- PostgreSQL 版 init-scripts の同名ファイルから自動生成したものです。
-- 手で編集せず、元ファイルを直してから再生成してください。

/*
マスタデータの投入 - 第5章データ品質管理用
*/

USE dbt_demo;
GO

-- product_category: 16 行
SET IDENTITY_INSERT zakka_mall.[product_category] ON;
GO
DECLARE @base_product_category BIGINT = (SELECT ISNULL(MAX([category_id]), 0) FROM zakka_mall.[product_category]);
INSERT INTO zakka_mall.[product_category] ([category_id], [category_name], [parent_category_id]) VALUES
(@base_product_category + 1, N'家具', null),
(@base_product_category + 2, N'キッチン用品', null),
(@base_product_category + 3, N'インテリア雑貨', null),
(@base_product_category + 4, N'文房具', null),
(@base_product_category + 5, N'ソファ', 1),
(@base_product_category + 6, N'テーブル', 1),
(@base_product_category + 7, N'椅子', 1),
(@base_product_category + 8, N'調理器具', 2),
(@base_product_category + 9, N'食器', 2),
(@base_product_category + 10, N'収納用品', 2),
(@base_product_category + 11, N'照明', 3),
(@base_product_category + 12, N'クッション', 3),
(@base_product_category + 13, N'フォトフレーム', 3),
(@base_product_category + 14, N'ノート', 4),
(@base_product_category + 15, N'ペン', 4),
(@base_product_category + 16, N'ファイル', 4);
GO
SET IDENTITY_INSERT zakka_mall.[product_category] OFF;
GO

-- product: 15 行
SET IDENTITY_INSERT zakka_mall.[product] ON;
GO
DECLARE @base_product BIGINT = (SELECT ISNULL(MAX([product_id]), 0) FROM zakka_mall.[product]);
INSERT INTO zakka_mall.[product] ([product_id], [product_name], [category_id], [price], [cost], [stock_quantity], [is_active]) VALUES
(@base_product + 1, N'北欧風ソファ 3人掛け', 5, 89800.00, 45000.00, 12, 1),
(@base_product + 2, N'ダイニングテーブル オーク材', 6, 65000.00, 32000.00, 8, 1),
(@base_product + 3, N'オフィスチェア エルゴノミクス', 7, 28000.00, 14000.00, 25, 1),
(@base_product + 4, N'ステンレス包丁セット', 8, 12800.00, 6400.00, 50, 1),
(@base_product + 5, N'陶器プレートセット', 9, 4500.00, 2250.00, 100, 1),
(@base_product + 6, N'', 10, 2800.00, 1400.00, 30, 1),
(@base_product + 7, N'LED デスクライト', 11, -1500.00, 750.00, 20, 1),
(@base_product + 8, N'クッション カバー付き', 12, 3200.00, null, 45, 1),
(@base_product + 9, N'写真立て 木製', 13, 1800.00, 900.00, -5, 1),
(@base_product + 10, N'ノート A4 無地', 14, 580.00, 290.00, 200, 0),
(@base_product + 11, N'ノート A4 無地', 14, 580.00, 290.00, 150, 1),
(@base_product + 12, N'ボールペン 黒', 15, 120.00, 60.00, 500, 1),
(@base_product + 13, N'ボールペン　黒', 15, 120.00, 60.00, 300, 1),
(@base_product + 14, N'クリアファイル A4', 16, 180.00, 90.00, 200, 1),
(@base_product + 15, N'クリアファイル A4 20ポケット', 16, 350.00, 175.00, 150, 1);
GO
SET IDENTITY_INSERT zakka_mall.[product] OFF;
GO

-- customer: 10 行
SET IDENTITY_INSERT zakka_mall.[customer] ON;
GO
DECLARE @base_customer BIGINT = (SELECT ISNULL(MAX([customer_id]), 0) FROM zakka_mall.[customer]);
INSERT INTO zakka_mall.[customer] ([customer_id], [customer_name], [email], [phone], [registration_date], [status], [birth_date]) VALUES
(@base_customer + 1, N'田中太郎', N'tanaka@example.com', N'090-1234-5678', N'2024-01-15', N'active', N'1985-03-20'),
(@base_customer + 2, N'佐藤花子', N'sato@example.com', N'080-9876-5432', N'2024-02-20', N'active', N'1990-07-15'),
(@base_customer + 3, N'鈴木一郎', N'suzuki@example.com', N'070-5555-1111', N'2024-03-10', N'active', N'1988-12-03'),
(@base_customer + 4, N'', N'empty_name@example.com', N'090-1111-2222', N'2024-04-01', N'active', N'1992-05-10'),
(@base_customer + 5, N'山田次郎', N'invalid-email', N'080-3333-4444', N'2024-04-15', N'active', N'1987-09-25'),
(@base_customer + 6, N'高橋三郎', N'takahashi@example.com', N'090-abcd-efgh', N'2024-05-01', N'active', N'1995-01-30'),
(@base_customer + 7, N'伊藤四郎', N'ito@example.com', N'080-7777-8888', DATEADD(day, 365, CAST(SYSDATETIME() AS DATE)), N'active', N'1983-11-12'),
(@base_customer + 8, N'渡辺五郎', N'watanabe@example.com', N'070-9999-0000', N'2024-06-01', N'active', DATEADD(day, 365, CAST(SYSDATETIME() AS DATE))),
(@base_customer + 9, N'田中太郎', N'tanaka2@example.com', N'090-1234-5679', N'2024-07-01', N'active', N'1985-03-20'),
(@base_customer + 10, N'佐藤花子', N'sato2@example.com', N'080-9876-5433', N'2024-07-15', N'inactive', N'1990-07-16');
GO
SET IDENTITY_INSERT zakka_mall.[customer] OFF;
GO

