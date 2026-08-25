{{
  config(
    materialized='view',
    tags=['staging', 'order']
  )
}}

with source as (
    select * from {{ source('zakka_mall', 'order') }}
),

cleaned as (
    select
        order_id,
        customer_id,
        order_number,
        order_date,
        order_status,
        subtotal,
        tax_amount,
        shipping_fee,
        total_amount,
        shipping_address_id,
        billing_address_id,
        created_at,
        updated_at,
        order_metadata,

        -- 時間ディメンション
        -- PostgreSQL の extract(...) は T-SQL の datepart(...) に対応する。
        datepart(year, order_date) as order_year,
        datepart(month, order_date) as order_month,
        datepart(day, order_date) as order_day,

        -- PostgreSQL の extract(dow) は 0=日曜。
        -- T-SQL の datepart(weekday, ...) は 1 始まりかつ SET DATEFIRST に依存して
        -- 値がずれるため、そのまま置き換えると曜日が静かに 1 日ずれる。
        -- 1900-01-07 は日曜日なので、そこからの経過日数を 7 で割った余りを取れば
        -- DATEFIRST の設定に一切左右されず 0=日曜 が得られる。
        datediff(day, '1900-01-07', order_date) % 7 as order_day_of_week,

        datepart(quarter, order_date) as order_quarter,

        -- 曜日名
        case datediff(day, '1900-01-07', order_date) % 7
            when 0 then N'日曜日'
            when 1 then N'月曜日'
            when 2 then N'火曜日'
            when 3 then N'水曜日'
            when 4 then N'木曜日'
            when 5 then N'金曜日'
            when 6 then N'土曜日'
        end as order_day_name,

        -- 注文金額区分
        case
            when total_amount < 3000 then 'small'
            when total_amount < 10000 then 'medium'
            when total_amount < 30000 then 'large'
            else 'extra_large'
        end as order_size_segment,

        -- データ品質フラグ
        -- 注: total_amount は DDL で計算列 (AS (subtotal + tax_amount + shipping_fee) PERSISTED) として
        -- 定義されており、DB 側で物理的に整合性が保証されている。よって
        -- total_amount != (subtotal + tax_amount + shipping_fee) は常に false になるため、
        -- is_valid_record では total_amount > 0 のチェックのみ実施する。
        cast(case
            when total_amount <= 0 then 0
            else 1
        end as bit) as is_valid_record

    from source
)

select * from cleaned
