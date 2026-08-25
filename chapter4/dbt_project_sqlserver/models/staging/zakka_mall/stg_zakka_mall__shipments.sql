{{
  config(
    materialized='view',
    tags=['staging', 'shipment']
  )
}}

with source as (
    select * from {{ source('zakka_mall', 'shipment') }}
),

cleaned as (
    select
        shipment_id,
        order_id,
        tracking_number,
        carrier,
        shipment_status,
        shipped_date,
        estimated_delivery_date,
        actual_delivery_date,
        created_at,
        updated_at,
        tracking_details,

        -- 配送完了フラグ
        cast(case when shipment_status = 'delivered' then 1 else 0 end as bit) as is_delivered,
        cast(case when shipment_status = 'returned' then 1 else 0 end as bit) as is_returned,

        -- リードタイム（shipped_date から actual_delivery_date までの日数）
        -- PostgreSQL の date 同士の減算は T-SQL では datediff(day, ...) に置き換える。
        case
            when shipped_date is not null and actual_delivery_date is not null
                then datediff(day, shipped_date, actual_delivery_date)
            else null
        end as delivery_lead_time_days,

        -- 配送遅延フラグ（予定日より遅れたか）
        -- 比較式そのものを列にはできないので case で BIT に落とす。
        -- どちらかが NULL のときは NULL のまま（PostgreSQL 版と同じ三値の挙動）。
        case
            when actual_delivery_date is not null and estimated_delivery_date is not null
                then cast(case when actual_delivery_date > estimated_delivery_date then 1 else 0 end as bit)
            else null
        end as is_delayed,

        -- データ品質フラグ
        cast(case
            when shipment_status = 'delivered' and actual_delivery_date is null then 0
            when shipped_date is not null and actual_delivery_date is not null and shipped_date > actual_delivery_date then 0
            else 1
        end as bit) as is_valid_record

    from source
)

select * from cleaned
