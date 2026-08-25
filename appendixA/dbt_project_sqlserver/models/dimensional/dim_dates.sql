-- 日付ディメンション
--
-- Grain: 1 row per date_day
-- Business process: （時間軸の汎用ディメンション）
--
-- dbt_utils.date_spine で dbt_project.yml の vars（start_date / end_date）で指定した
-- 範囲の日付系列を生成し、年月日・四半期・曜日・会計年度（4 月始まり）などの属性を付与する。
-- MetricFlow の time spine として dimensional/models.yml 側で登録している。
{{
  config(
    materialized='table',
    tags=['dimensional', 'dimension']
  )
}}
--
-- SQL Server 版での読み替え:
--   extract(year from d)     -> datepart(year, d)
--   extract(dow from d)      -> datediff(day, '1900-01-07', d) % 7
--                               （datepart(weekday, ...) は SET DATEFIRST に依存して
--                                 値がずれるため使わない。1900-01-07 は日曜日）
--   extract(week from d)     -> datepart(iso_week, d)（PostgreSQL の week は ISO 週番号）
--   'Q' || x                 -> concat('Q', x)
--   date_trunc('month', d) + interval '1 month' - interval '1 day'
--                            -> eomonth(d)
--   dbt_utils.date_spine     -> macros/sqlserver__date_spine.sql に差し替え

with date_spine as (
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('" ~ var('start_date') ~ "' as date)",
        end_date="cast('" ~ var('end_date') ~ "' as date)"
    ) }}),

date_dimension as (
    select
        date_day as date_key,
        date_day,
        datepart(year, date_day) as year,
        datepart(month, date_day) as month,
        datepart(day, date_day) as day,
        datepart(quarter, date_day) as quarter,
        datediff(day, '1900-01-07', date_day) % 7 as day_of_week,
        datepart(dayofyear, date_day) as day_of_year,
        datepart(iso_week, date_day) as week_of_year,

        -- 日本語の曜日名
        case datediff(day, '1900-01-07', date_day) % 7
            when 0 then N'日曜日'
            when 1 then N'月曜日'
            when 2 then N'火曜日'
            when 3 then N'水曜日'
            when 4 then N'木曜日'
            when 5 then N'金曜日'
            when 6 then N'土曜日'
        end as day_name,

        -- 月名
        case datepart(month, date_day)
            when 1 then N'1月'
            when 2 then N'2月'
            when 3 then N'3月'
            when 4 then N'4月'
            when 5 then N'5月'
            when 6 then N'6月'
            when 7 then N'7月'
            when 8 then N'8月'
            when 9 then N'9月'
            when 10 then N'10月'
            when 11 then N'11月'
            when 12 then N'12月'
        end as month_name,

        -- 四半期名
        concat('Q', datepart(quarter, date_day)) as quarter_name,

        -- 平日・休日フラグ
        case
            when datediff(day, '1900-01-07', date_day) % 7 in (0, 6) then N'休日'
            else N'平日'
        end as weekday_flag,

        -- 月初・月末フラグ
        cast(case when datepart(day, date_day) = 1 then 1 else 0 end as bit) as is_month_start,

        cast(case when date_day = eomonth(date_day) then 1 else 0 end as bit) as is_month_end,

        -- 年度（4月始まり）
        case
            when datepart(month, date_day) >= 4 then datepart(year, date_day)
            else datepart(year, date_day) - 1
        end as fiscal_year,

        -- 年度四半期
        case
            when datepart(month, date_day) in (4, 5, 6) then 1
            when datepart(month, date_day) in (7, 8, 9) then 2
            when datepart(month, date_day) in (10, 11, 12) then 3
            else 4
        end as fiscal_quarter

    from date_spine
)

select * from date_dimension
