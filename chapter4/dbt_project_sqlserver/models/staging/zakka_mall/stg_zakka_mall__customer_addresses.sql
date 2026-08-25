{{
  config(
    materialized='view',
    tags=['staging', 'customer']
  )
}}

with source as (
    select * from {{ source('zakka_mall', 'customer_address') }}
),

cleaned as (
    select
        address_id,
        customer_id,
        address_type,
        postal_code,
        prefecture,
        city,
        address_line1,
        address_line2,
        is_default,
        created_at,
        updated_at,

        -- 正規化された住所
        -- concat_ws は SQL Server 2017 以降で利用可能。
        concat_ws(
            ' ',
            prefecture,
            city,
            address_line1,
            coalesce(address_line2, '')
        ) as full_address,

        -- 地域区分
        -- 日本語リテラルは必ず N'...' を付ける。付け忘れると照合順序によっては
        -- 比較が成立せず、全件が 'その他' に落ちて is_valid_record が 0 になる。
        case
            when prefecture in (N'北海道') then N'北海道'
            when prefecture in (N'青森県', N'岩手県', N'宮城県', N'秋田県', N'山形県', N'福島県') then N'東北'
            when prefecture in (N'茨城県', N'栃木県', N'群馬県', N'埼玉県', N'千葉県', N'東京都', N'神奈川県') then N'関東'
            when prefecture in (N'新潟県', N'富山県', N'石川県', N'福井県', N'山梨県', N'長野県', N'岐阜県', N'静岡県', N'愛知県') then N'中部'
            when prefecture in (N'三重県', N'滋賀県', N'京都府', N'大阪府', N'兵庫県', N'奈良県', N'和歌山県') then N'関西'
            when prefecture in (N'鳥取県', N'島根県', N'岡山県', N'広島県', N'山口県') then N'中国'
            when prefecture in (N'徳島県', N'香川県', N'愛媛県', N'高知県') then N'四国'
            when prefecture in (N'福岡県', N'佐賀県', N'長崎県', N'熊本県', N'大分県', N'宮崎県', N'鹿児島県', N'沖縄県') then N'九州・沖縄'
            else N'その他'
        end as region

    from source
),

with_quality as (
    select
        *,

        -- データ品質フラグ（DB 制約に頼れないビジネスルールを検証）
        -- 形式・値域に関する検証のみを is_valid_record に集中させる。
        --
        -- PostgreSQL 版は正規表現 !~ '^[0-9]{3}-?[0-9]{4}$' を使っていたが、
        -- SQL Server 2022 に正規表現関数は無い（REGEXP_LIKE は SQL Server 2025 以降）。
        -- LIKE のパターンマッチで同等の判定を行う。LIKE は長さを固定しないため、
        -- len() で桁数も併せて縛らないと 8 桁以上の文字列が通ってしまう点に注意。
        cast(case
            when not (
                (len(postal_code) = 8 and postal_code like '[0-9][0-9][0-9]-[0-9][0-9][0-9][0-9]')
                or (len(postal_code) = 7 and postal_code like '[0-9][0-9][0-9][0-9][0-9][0-9][0-9]')
            ) then 0
            -- 住所詳細が空文字列のみ
            when trim(address_line1) = '' then 0
            -- 都道府県が 47 都道府県以外（region 判定で「その他」になるケース）
            when region = N'その他' then 0
            else 1
        end as bit) as is_valid_record

    from cleaned
)

select * from with_quality
