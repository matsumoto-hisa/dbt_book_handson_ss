{{
  config(
    materialized='view',
    tags=['staging', 'customer']
  )
}}

with

source as (
    select * from {{ source('zakka_mall', 'customer') }}
),

renamed as (
    select
        -- ids
        -- IDENTITY 属性を断ち切るために明示キャストしている。
        -- SQL Server では SELECT INTO で作ったテーブルが元の列の IDENTITY 属性を
        -- 引き継ぐため、この staging ビューをそのまま snapshot の入力にすると
        -- スナップショットテーブル側も ID 列になり、
        -- 「IDENTITY_INSERT が OFF のときは明示的な値を挿入できません」で失敗する。
        cast(customer_id as bigint) as customer_id,

        -- strings
        customer_name,
        email,
        phone,
        status,

        -- dates
        registration_date,
        birth_date,

        -- timestamps
        created_at,
        updated_at,

        -- calculated fields
        -- 年齢
        -- PostgreSQL は age() が返す interval から年を取り出せばよいが、
        -- T-SQL に age() は無い。datediff(year, ...) は「年の差」しか見ず、
        -- 誕生日前でも 1 加算されてしまうため、誕生日が未到来なら 1 引く。
        case
            when birth_date is not null
                then cast(
                    datediff(year, birth_date, {{ book_current_date() }})
                    - case
                        when dateadd(year, datediff(year, birth_date, {{ book_current_date() }}), birth_date)
                             > {{ book_current_date() }}
                        then 1 else 0
                      end
                    as bigint)
        end as age

    from source
)

select * from renamed
