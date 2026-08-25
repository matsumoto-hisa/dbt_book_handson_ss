-- このファイルは tools/pg_to_tsql_data.py が
-- PostgreSQL 版 init-scripts の同名ファイルから自動生成したものです。
-- 手で編集せず、元ファイルを直してから再生成してください。

/*
トランザクションデータの投入 - 第5章データ品質管理用

日付はすべて CURRENT_DATE 相対で指定する。読者がいつ環境を構築しても、
Source Freshness や月次トレンド分析が同じ結果になるようにするため。

created_at / updated_at には明示的な時刻を持たせる。省略すると DEFAULT NOW()
により全行がコンテナ起動時刻になり、時間帯の異常検知テストが
実行時刻に依存してしまう。
*/

USE dbt_demo;
GO

-- order_header: 12 行
SET IDENTITY_INSERT zakka_mall.[order_header] ON;
GO
DECLARE @base_order_header BIGINT = (SELECT ISNULL(MAX([order_id]), 0) FROM zakka_mall.[order_header]);
INSERT INTO zakka_mall.[order_header] ([order_id], [customer_id], [order_date], [order_status], [total_amount], [shipping_fee], [tax_amount], [created_at], [updated_at]) VALUES
(@base_order_header + 1, 1, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 89800.00, 800.00, 8980.00,
    DATEADD(second, 36900, CAST(CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 36900, CAST(CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 2, 2, DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'delivered', 58200.00, 1200.00, 5820.00,
    DATEADD(second, 52800, CAST(DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 52800, CAST(DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_header + 3, 3, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 94500.00, 600.00, 9450.00,
    DATEADD(second, 39900, CAST(CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 39900, CAST(CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 4, 5, DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'shipped', 67500.00, 500.00, 6750.00,
    DATEADD(second, 58800, CAST(DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 58800, CAST(DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_header + 5, 2, CAST((DATEADD(month, -5, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 4500.00, 300.00, 450.00,
    DATEADD(second, 48600, CAST(CAST((DATEADD(month, -5, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 48600, CAST(CAST((DATEADD(month, -5, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 6, 6, CAST((DATEADD(month, -4, CAST(SYSDATETIME() AS DATE))) AS DATE), N'pending', 12800.00, 400.00, 1280.00,
    DATEADD(second, 35100, CAST(CAST((DATEADD(month, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 35100, CAST(CAST((DATEADD(month, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 7, 1, CAST((DATEADD(day, 180, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 3200.00, 200.00, 320.00,
    DATEADD(second, 54600, CAST(CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 54600, CAST(CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 8, 9, DATEADD(day, 2, CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'delivered', -1500.00, 300.00, -150.00,
    DATEADD(second, 43200, CAST(DATEADD(day, 2, CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 43200, CAST(DATEADD(day, 2, CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_header + 9, 3, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE), N'cancelled', 0.00, 0.00, 0.00,
    DATEADD(second, 12300, CAST(CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 12300, CAST(CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 10, 10, DATEADD(day, 10, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'delivered', 1800.00, null, 180.00,
    DATEADD(second, 64200, CAST(DATEADD(day, 10, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 64200, CAST(DATEADD(day, 10, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_header + 11, 2, CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE), N'delivered', 5000.00, 300.00, 500.00,
    DATEADD(second, 38100, CAST(CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 38100, CAST(CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_header + 12, 4, DATEADD(day, 5, CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE)), N'processing', 15000.00, 500.00, 1500.00,
    DATEADD(second, 15300, CAST(DATEADD(day, 5, CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 15300, CAST(DATEADD(day, 5, CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)));
GO
SET IDENTITY_INSERT zakka_mall.[order_header] OFF;
GO

-- order_detail: 13 行
SET IDENTITY_INSERT zakka_mall.[order_detail] ON;
GO
DECLARE @base_order_detail BIGINT = (SELECT ISNULL(MAX([order_detail_id]), 0) FROM zakka_mall.[order_detail]);
INSERT INTO zakka_mall.[order_detail] ([order_detail_id], [order_id], [product_id], [quantity], [unit_price], [line_total], [created_at]) VALUES
(@base_order_detail + 1, 1, 1, 1, 89800.00, 89800.00, DATEADD(second, 36900, CAST(CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 2, 2, 2, 2, 29100.00, 58200.00, DATEADD(second, 52800, CAST(DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_detail + 3, 3, 3, 1, 94500.00, 94500.00, DATEADD(second, 39900, CAST(CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 4, 4, 4, 1, 45000.00, 45000.00, DATEADD(second, 58800, CAST(DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_detail + 5, 4, 5, 1, 22500.00, 22500.00, DATEADD(second, 58800, CAST(DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_detail + 6, 5, 5, 1, 4500.00, 4500.00, DATEADD(second, 48600, CAST(CAST((DATEADD(month, -5, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 7, 6, 4, 1, 12800.00, 12800.00, DATEADD(second, 35100, CAST(CAST((DATEADD(month, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 8, 7, 8, -2, 3200.00, -6400.00, DATEADD(second, 54600, CAST(CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 9, 8, 7, 1, -1500.00, -1500.00, DATEADD(second, 43200, CAST(DATEADD(day, 2, CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_detail + 10, 9, 9, 0, 1800.00, 0.00, DATEADD(second, 12300, CAST(CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 11, 10, 12, 1, 1800.00, 1800.00, DATEADD(second, 64200, CAST(DATEADD(day, 10, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_order_detail + 12, 11, 13, 2, 2500.00, 5000.00, DATEADD(second, 38100, CAST(CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_order_detail + 13, 12, 14, 3, 5000.00, 15000.00, DATEADD(second, 15300, CAST(DATEADD(day, 5, CAST((DATEADD(month, -1, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)));
GO
SET IDENTITY_INSERT zakka_mall.[order_detail] OFF;
GO

-- payment: 12 行
SET IDENTITY_INSERT zakka_mall.[payment] ON;
GO
DECLARE @base_payment BIGINT = (SELECT ISNULL(MAX([payment_id]), 0) FROM zakka_mall.[payment]);
INSERT INTO zakka_mall.[payment] ([payment_id], [order_id], [payment_date], [payment_amount], [payment_status], [payment_method], [created_at], [updated_at]) VALUES
(@base_payment + 1, 1, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE), 89800.00, N'completed', N'credit_card',
    DATEADD(second, 37200, CAST(CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 37200, CAST(CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 2, 2, DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)), 58200.00, N'completed', N'bank_transfer',
    DATEADD(second, 53100, CAST(DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 53100, CAST(DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_payment + 3, 3, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE), 94500.00, N'pending', N'credit_card',
    DATEADD(second, 40200, CAST(CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 40200, CAST(CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 4, 4, DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)), 67500.00, N'completed', N'digital_wallet',
    DATEADD(second, 59100, CAST(DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 59100, CAST(DATEADD(day, 5, CAST((DATEADD(month, -12, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_payment + 5, 5, CAST((DATEADD(month, -5, CAST(SYSDATETIME() AS DATE))) AS DATE), 4500.00, N'completed', N'cash_on_delivery',
    DATEADD(second, 48900, CAST(CAST((DATEADD(month, -5, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 48900, CAST(CAST((DATEADD(month, -5, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 6, 1, CAST((DATEADD(month, -4, CAST(SYSDATETIME() AS DATE))) AS DATE), 89800.00, N'completed', N'credit_card',
    DATEADD(second, 35400, CAST(CAST((DATEADD(month, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 35400, CAST(CAST((DATEADD(month, -4, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 7, 7, CAST((DATEADD(day, 180, CAST(SYSDATETIME() AS DATE))) AS DATE), 3200.00, N'completed', N'credit_card',
    DATEADD(second, 54900, CAST(CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 54900, CAST(CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 8, 8, DATEADD(day, 2, CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)), -1500.00, N'failed', N'credit_card',
    DATEADD(second, 43500, CAST(DATEADD(day, 2, CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 43500, CAST(DATEADD(day, 2, CAST((DATEADD(month, -3, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_payment + 9, 1, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE), 89800.00, N'completed', N'unknown_method',
    DATEADD(second, 37500, CAST(CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 37500, CAST(CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 10, 2, DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)), 100000.00, N'completed', N'credit_card',
    DATEADD(second, 53400, CAST(DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 53400, CAST(DATEADD(day, 3, CAST((DATEADD(month, -24, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2))),
(@base_payment + 11, 9, null, 0.00, N'pending', null,
    DATEADD(second, 12600, CAST(CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2)), DATEADD(second, 12600, CAST(CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE) AS DATETIME2))),
(@base_payment + 12, 10, DATEADD(day, 10, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE)), 2280.00, N'completed', N'credit_card',
    DATEADD(second, 64500, CAST(DATEADD(day, 10, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)), DATEADD(second, 64500, CAST(DATEADD(day, 10, CAST((DATEADD(month, -2, CAST(SYSDATETIME() AS DATE))) AS DATE)) AS DATETIME2)));
GO
SET IDENTITY_INSERT zakka_mall.[payment] OFF;
GO

UPDATE zakka_mall.[product] SET stock_quantity = stock_quantity - 1 WHERE product_id = 1;
GO

UPDATE zakka_mall.[product] SET stock_quantity = stock_quantity - 1 WHERE product_id = 2;
GO

UPDATE zakka_mall.[product] SET stock_quantity = stock_quantity - 1 WHERE product_id = 3;
GO

