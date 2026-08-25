{% macro add_sample_data_changes() %}
  {#
    SCD Type 2 の履歴管理の挙動確認用サンプルデータ更新マクロ（SQL Server 版）。

    顧客・商品・注文の一部を UPDATE / INSERT し、base_dim 再ビルド →
    dbt snapshot → dbt run の流れで dim_customers / dim_products /
    fct_orders に新旧バージョンが履歴として保持される様子を確認できる。

    PostgreSQL 版との差異:
      * zakka_mall."order"   → zakka_mall.[order]
      * CURRENT_DATE         → CAST(SYSDATETIME() AS DATE)
      * CURRENT_DATE + 3     → DATEADD(day, 3, CAST(SYSDATETIME() AS DATE))
      * to_char(d,'YYYYMMDD')→ FORMAT(d, 'yyyyMMdd')
      * 文字列連結 ||        → CONCAT(...)
      * true / false         → 1 / 0
      * 日本語リテラル       → N'...'（付け忘れると照合順序次第で '?' に化ける）

    なお order_number は AFTER INSERT トリガーが自動採番するため、
    PostgreSQL 版と同じく INSERT 時には指定しない。

    使用方法:
    dbt run-operation add_sample_data_changes
    dbt run --select base_dim_customers base_dim_products
    dbt snapshot
    dbt run --select marts.core
  #}

  {% set sql_statements = [
    "-- 既存顧客の情報更新（メールアドレス変更、ステータス変更）
    UPDATE zakka_mall.customer
     SET
         email = N'tanaka.taro.new@example.com',
         status = N'inactive'
     WHERE customer_id = 1",

    "UPDATE zakka_mall.customer
     SET
         phone = N'090-9999-9999',
         status = N'suspended'
     WHERE customer_id = 2",

    "-- 既存商品の価格変更
    UPDATE zakka_mall.product
     SET
         unit_price = 1200.00,
         status = N'active'
     WHERE product_id = 1",

    "UPDATE zakka_mall.product
     SET
         unit_price = 2800.00,
         status = N'discontinued'
     WHERE product_id = 3",

    "-- 既存注文のステータス更新
    UPDATE zakka_mall.[order]
     SET
         order_status = N'shipped'
     WHERE order_id = 1",

    "UPDATE zakka_mall.[order]
     SET
         order_status = N'delivered',
         shipping_fee = 800.00
     WHERE order_id = 2",

    "-- 新規顧客の追加 (customer_id : 51, 52)
    INSERT INTO zakka_mall.customer (customer_name, email, phone, registration_date, status)
     VALUES
         (N'新規太郎', N'shinki.taro@example.com', N'080-1111-2222', CAST(SYSDATETIME() AS DATE), N'active'),
         (N'新規花子', N'shinki.hanako@example.com', N'080-3333-4444', CAST(SYSDATETIME() AS DATE), N'active')",

    "-- 新規顧客の住所追加 (address_id : 52, 53)
    INSERT INTO zakka_mall.customer_address (customer_id, address_type, postal_code, prefecture, city, address_line1, is_default)
     VALUES
         (51, N'both', N'100-0001', N'東京都', N'千代田区', N'千代田1-1-1', 1),
         (52, N'both', N'150-0001', N'東京都', N'渋谷区', N'渋谷2-2-2', 1)",

    "-- 新規商品の追加 (product_id : 49, 50)
    INSERT INTO zakka_mall.product (product_name, product_code, sku, category_id, supplier_id, unit_price, description, status)
     VALUES
         (N'新商品A', N'NEW001', N'SKU-NEW001', 1, 1, 1500.00, N'新しく追加された商品A', N'active'),
         (N'新商品B', N'NEW002', N'SKU-NEW002', 2, 2, 2500.00, N'新しく追加された商品B', N'active')",

    "-- 新規商品の在庫追加 (inventory_id : 49, 50)
    INSERT INTO zakka_mall.inventory (product_id, quantity_on_hand, reorder_level, reorder_quantity)
     VALUES
         (49, 100, 10, 50),
         (50, 50, 5, 25)",

    "-- 新規注文の追加（order_id は IDENTITY で自動採番される）
    -- snapshot 実行後の日付にすることで、SCD Type 2 の新規バージョンと期間マッチで結合する
    -- customer_id = 1 は属性を更新した既存顧客。過去の注文が旧バージョンと、
    -- この注文が新バージョンと結合されることで期間マッチの両面が確認できる
    INSERT INTO zakka_mall.[order] (customer_id, order_date, order_status, subtotal, tax_amount, shipping_fee, shipping_address_id, billing_address_id)
     VALUES
         (1, CAST(SYSDATETIME() AS DATE), N'processing', 2400.00, 240.00, 500.00, 1, 1),
         (51, CAST(SYSDATETIME() AS DATE), N'pending', 1500.00, 150.00, 500.00, 52, 52),
         (52, CAST(SYSDATETIME() AS DATE), N'processing', 2500.00, 250.00, 500.00, 53, 53)",

    "-- 新規注文明細の追加
    -- order_id はサブクエリで引く。ハードコードするとサンプルデータの件数を
    -- 変えたときに既存の注文へ明細が付いてしまうため
    -- customer_id = 1 の明細は価格改定した product_id = 1 を指定し、
    -- 商品ディメンションでも新バージョン（改定後の単価）と結合されることを示す
    INSERT INTO zakka_mall.order_item (order_id, product_id, quantity, unit_price)
     VALUES
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 1 AND order_date = CAST(SYSDATETIME() AS DATE)), 1, 2, 1200.00),
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 51 AND order_date = CAST(SYSDATETIME() AS DATE)), 49, 1, 1500.00),
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 52 AND order_date = CAST(SYSDATETIME() AS DATE)), 50, 1, 2500.00)",

    "-- 新規支払い情報の追加
    INSERT INTO zakka_mall.payment (order_id, payment_method, payment_status, payment_amount, payment_date)
     VALUES
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 1 AND order_date = CAST(SYSDATETIME() AS DATE)), N'credit_card', N'completed', 3140.00, CAST(SYSDATETIME() AS DATE)),
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 51 AND order_date = CAST(SYSDATETIME() AS DATE)), N'credit_card', N'completed', 2150.00, CAST(SYSDATETIME() AS DATE)),
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 52 AND order_date = CAST(SYSDATETIME() AS DATE)), N'bank_transfer', N'pending', 3250.00, NULL)",

    "-- 新規配送情報の追加
    INSERT INTO zakka_mall.shipment (order_id, tracking_number, carrier, shipment_status, estimated_delivery_date)
     VALUES
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 1 AND order_date = CAST(SYSDATETIME() AS DATE)), CONCAT(N'TRK-', FORMAT(CAST(SYSDATETIME() AS DATE), 'yyyyMMdd'), N'-003'), N'ヤマト運輸', N'preparing', DATEADD(day, 3, CAST(SYSDATETIME() AS DATE))),
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 51 AND order_date = CAST(SYSDATETIME() AS DATE)), CONCAT(N'TRK-', FORMAT(CAST(SYSDATETIME() AS DATE), 'yyyyMMdd'), N'-001'), N'ヤマト運輸', N'preparing', DATEADD(day, 4, CAST(SYSDATETIME() AS DATE))),
         ((SELECT order_id FROM zakka_mall.[order] WHERE customer_id = 52 AND order_date = CAST(SYSDATETIME() AS DATE)), CONCAT(N'TRK-', FORMAT(CAST(SYSDATETIME() AS DATE), 'yyyyMMdd'), N'-002'), N'佐川急便', N'preparing', DATEADD(day, 5, CAST(SYSDATETIME() AS DATE)))"
  ] %}

    {% if execute %}
        {{ log("=== 履歴管理確認用データの追加を開始します ===", info=true) }}

        {% for sql_statement in sql_statements %}
            {% set result = run_query(sql_statement) %}
            {{ log("✓ SQL実行完了: " ~ sql_statement[:50] ~ "...", info=true) }}
        {% endfor %}

        {{ log("=== データ追加が完了しました ===", info=true) }}

    {% endif %}

{% endmacro %}
