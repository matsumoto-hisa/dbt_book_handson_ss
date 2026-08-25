{{
  config(
    materialized='table',
    tags=['mart', 'order']
  )
}}

with

orders as (
    select * from {{ ref('stg_zakka_mall__orders') }}
),

customers as (
    select * from {{ ref('stg_zakka_mall__customers') }}
),

payments as (
    select * from {{ ref('stg_zakka_mall__payments') }}
),

order_details as (
    select * from {{ ref('stg_zakka_mall__order_details') }}
),

order_summary as (
    select
        order_id,
        count(order_detail_id) as item_count,
        sum(quantity) as total_quantity
    from order_details
    group by order_id
),

-- 支払いを注文単位に 1 行へ集約する。
-- PostgreSQL 版は最新の支払い方法を
--   (array_agg(payment_method order by payment_date desc nulls last))[1]
-- で取り出していたが、T-SQL に配列型も array_agg も無い。
-- 「payment_date の降順（NULL は最後）で 1 件目」という意味をそのまま
-- ウィンドウ関数の順位付けで表現する。
payments_ranked as (
    select
        order_id,
        payment_status,
        payment_method,
        payment_date,
        row_number() over (
            partition by order_id
            -- T-SQL の order by は NULL を先頭に置くため、
            -- NULL を最後に回す並べ替えキーを明示的に足す
            order by case when payment_date is null then 1 else 0 end,
                     payment_date desc
        ) as payment_recency_rank
    from payments
),

payment_summary as (
    select
        order_id,
        -- ビジネス優先度に基づく支払いステータス
        case
            when count(case when payment_status = 'completed' then 1 end) > 0 then 'completed'
            when count(case when payment_status = 'failed' then 1 end) > 0 then 'failed'
            when count(case when payment_status = 'refunded' then 1 end) > 0 then 'refunded'
            else 'pending'
        end as payment_status,
        -- 最新の支払い方法（最新の支払い日に基づく）
        -- case の else を省くと NULL を含む集約になり、dbt-sqlserver が有効にしている
        -- ANSI_WARNINGS の下で「NULL 値は集計またはその他の SET 演算で削除されました」が
        -- 警告ではなくエラーとして返る。ランク 1 以外を空文字に寄せてから
        -- nullif で戻すことで、値を変えずに NULL の集約を避ける。
        nullif(max(case when payment_recency_rank = 1 then payment_method else '' end), '') as payment_method,
        -- 最新の支払い日
        max(payment_date) as payment_date
    from payments_ranked
    group by order_id
),

final as (
    select
        o.order_id,
        o.customer_id,
        c.customer_name,
        o.order_date,
        o.order_status,
        o.total_amount,
        o.shipping_fee,
        o.tax_amount,

        -- 支払い情報
        ps.payment_status,
        ps.payment_method,
        ps.payment_date,

        -- 注文詳細サマリー
        coalesce(os.item_count, 0) as item_count,
        coalesce(os.total_quantity, 0) as total_quantity

    from orders as o
    left join customers as c on o.customer_id = c.customer_id
    left join payment_summary as ps on o.order_id = ps.order_id
    left join order_summary as os on o.order_id = os.order_id
)

select * from final
