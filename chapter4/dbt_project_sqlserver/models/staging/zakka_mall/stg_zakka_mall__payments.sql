{{
  config(
    materialized='view',
    tags=['staging', 'payment']
  )
}}

with source as (
    select * from {{ source('zakka_mall', 'payment') }}
),

cleaned as (
    select
        payment_id,
        order_id,
        payment_method,
        payment_status,
        payment_amount,
        payment_date,
        transaction_id,
        gateway_response,
        created_at,
        updated_at,

        -- 決済成否フラグ（T-SQL に真偽値型が無いため BIT で表現）
        cast(case when payment_status = 'completed' then 1 else 0 end as bit) as is_completed,
        cast(case when payment_status = 'failed' then 1 else 0 end as bit) as is_failed,
        cast(case when payment_status = 'refunded' then 1 else 0 end as bit) as is_refunded,

        -- 決済種別（現金系 vs その他）
        case
            when payment_method in ('cash_on_delivery') then 'cash'
            else 'non_cash'
        end as payment_category,

        -- データ品質フラグ
        cast(case
            when payment_amount < 0 then 0
            when payment_status = 'completed' and payment_date is null then 0
            else 1
        end as bit) as is_valid_record

    from source
)

select * from cleaned
