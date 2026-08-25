{{
  config(
    materialized='view',
    tags=['staging', 'product']
  )
}}

with

source as (
    select * from {{ source('zakka_mall', 'product') }}
),

renamed as (
    select
        -- ids
        -- IDENTITY 属性を断ち切るために明示キャストしている。
        -- SQL Server では SELECT INTO で作ったテーブルが元の列の IDENTITY 属性を
        -- 引き継ぐため、この staging ビューをそのまま snapshot の入力にすると
        -- スナップショットテーブル側も ID 列になり、
        -- 「IDENTITY_INSERT が OFF のときは明示的な値を挿入できません」で失敗する。
        cast(product_id as bigint) as product_id,
        category_id,

        -- strings
        product_name,

        -- numerics
        price,
        cost,
        stock_quantity,

        -- booleans
        is_active,

        -- timestamps
        created_at,
        updated_at,

        -- calculated fields
        -- 利益率
        -- PostgreSQL の ::numeric(10, 2) は T-SQL の cast(... as decimal(10, 2)) に対応する。
        case
            when cost is not null and cost > 0 and price > 0
                then round(cast((price - cost) / price * 100 as decimal(10, 2)), 2)
            when (cost is null or cost = 0) and price > 0
                then cast(100.00 as decimal(10, 2))
            when (price is null or price = 0) and cost > 0
                then cast(-100.00 as decimal(10, 2))
            else null
        end as profit_margin

    from source
)

select * from renamed
