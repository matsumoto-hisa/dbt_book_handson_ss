{{
  config(
    materialized='view',
    tags=['staging', 'customer']
  )
}}

with source as (
    select * from {{ source('zakka_mall', 'customer') }}
),

cleaned as (
    select
        customer_id,
        phone,
        registration_date,
        status as customer_status,
        created_at,
        updated_at,
        trim(customer_name) as customer_name,
        lower(trim(email)) as email,

        -- 計算フィールド
        -- PostgreSQL: current_date - interval '30 days' → T-SQL: dateadd(day, -30, ...)
        case
            when registration_date >= dateadd(day, -30, cast(sysdatetime() as date)) then 'new'
            when registration_date >= dateadd(day, -365, cast(sysdatetime() as date)) then 'existing'
            else 'long_term'
        end as customer_tenure_segment,

        -- データ品質フラグ
        -- T-SQL に真偽値型は無いため BIT(1/0)で表現する。
        -- 下流でこの列を条件に使うときは `= 1` / `= 0` で比較すること。
        cast(case
            when customer_name is null or trim(customer_name) = '' then 0
            when email is null or trim(email) = '' then 0
            when email not like '%@%' then 0
            else 1
        end as bit) as is_valid_record

    from source
)

select * from cleaned
