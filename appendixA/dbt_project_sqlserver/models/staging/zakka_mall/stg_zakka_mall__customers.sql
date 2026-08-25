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
        -- 継続期間セグメントは var('analysis_as_of_date') を基準日として判定する。
        -- 区切りは「登録から 1 年未満 / 1〜2 年 / 2 年以上」。
        -- PostgreSQL の '...'::date - interval '1 year' は
        -- T-SQL では dateadd(year, -1, cast('...' as date)) に置き換える。
        case
            when registration_date >= dateadd(year, -1, cast('{{ var("analysis_as_of_date") }}' as date)) then 'new'
            when registration_date >= dateadd(year, -2, cast('{{ var("analysis_as_of_date") }}' as date)) then 'existing'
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
