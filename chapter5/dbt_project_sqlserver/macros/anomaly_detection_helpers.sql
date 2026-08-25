-- 異常検知支援マクロ集（SQL Server 版）
--
-- PostgreSQL 版からの読み替え:
--   stddev(x)                          -> stdev(x)
--   date_trunc('day', x)               -> datetrunc(day, x)  ※SQL Server 2022 以降
--   extract(epoch from (a - b)) / 3600 -> datediff(second, b, a) / 3600.0
--   extract(dow from x)                -> datediff(day, '1900-01-07', x) % 7
--                                         （datepart(weekday, ...) は SET DATEFIRST 依存でずれる）
--
-- 加えて、CTE（with 句）を一切使わず派生テーブルで書いている。
-- これらのマクロは呼び出し側で
--   with order_amount_outliers as ( {{ detect_statistical_outliers(...) }} )
-- のように CTE の中身として展開される。マクロ自身が with を出力すると
-- CTE が入れ子になり、T-SQL では「キーワード 'with' 付近に不適切な構文があります」で
-- 必ず失敗する（PostgreSQL は入れ子を許すので、この違いは移植時に必ず踏む）。

-- 統計的外れ値検出（Z-score方式）
{% macro detect_statistical_outliers(column_name, table_name, z_threshold=3) %}
  select *
  from (
    select
      base.*,
      abs((base.{{ column_name }} - stats.mean_value) / nullif(stats.std_value, 0)) as z_score
    from {{ table_name }} as base
    cross join (
      select
        avg({{ column_name }}) as mean_value,
        stdev({{ column_name }}) as std_value
      from {{ table_name }}
      where {{ column_name }} is not null
    ) as stats
    where base.{{ column_name }} is not null
  ) as outliers
  where z_score > {{ z_threshold }}
{% endmacro %}

-- データ鮮度チェック（カスタム閾値）
{% macro check_data_freshness(timestamp_column, table_name, hours_threshold=24) %}
  select
    max({{ timestamp_column }}) as latest_timestamp,
    -- current_timestamp は T-SQL の予約語。別名にそのまま使えないため角括弧で囲む。
    {{ dbt.current_timestamp() }} as [current_timestamp],
    datediff(second, max({{ timestamp_column }}), {{ dbt.current_timestamp() }}) / 3600.0 as hours_since_last_update
  from {{ table_name }}
  having datediff(second, max({{ timestamp_column }}), {{ dbt.current_timestamp() }}) / 3600.0 > {{ hours_threshold }}
{% endmacro %}

-- 異常パターン検知（前日比較）
{% macro detect_daily_anomalies(metric_column, timestamp_column, table_name, threshold_percent=50) %}
  select
    metric_date,
    daily_value,
    previous_day_value,
    case
      when previous_day_value > 0 then
        abs((daily_value - previous_day_value) / previous_day_value * 100)
      else null
    end as percent_change
  from (
    select
      daily_metrics.*,
      lag(daily_value) over (order by metric_date) as previous_day_value
    from (
      select
        datetrunc(day, {{ timestamp_column }}) as metric_date,
        sum({{ metric_column }}) as daily_value
      from {{ table_name }}
      group by datetrunc(day, {{ timestamp_column }})
    ) as daily_metrics
  ) as with_previous
  where
    previous_day_value is not null
    and case
      when previous_day_value > 0 then
        abs((daily_value - previous_day_value) / previous_day_value * 100)
      else 0
    end > {{ threshold_percent }}
{% endmacro %}

-- 季節性を考慮した異常検知
{% macro detect_seasonal_anomalies(metric_column, timestamp_column, table_name, day_of_week_threshold=30) %}
  select
    wp.metric_date,
    wp.day_of_week,
    wp.daily_value,
    ds.avg_value as expected_value,
    abs(wp.daily_value - ds.avg_value) / nullif(ds.std_value, 0) as z_score
  from (
    select
      datediff(day, '1900-01-07', {{ timestamp_column }}) % 7 as day_of_week,
      datetrunc(day, {{ timestamp_column }}) as metric_date,
      sum({{ metric_column }}) as daily_value
    from {{ table_name }}
    group by
      datediff(day, '1900-01-07', {{ timestamp_column }}) % 7,
      datetrunc(day, {{ timestamp_column }})
  ) as wp
  inner join (
    select
      day_of_week,
      avg(daily_value) as avg_value,
      stdev(daily_value) as std_value
    from (
      select
        datediff(day, '1900-01-07', {{ timestamp_column }}) % 7 as day_of_week,
        datetrunc(day, {{ timestamp_column }}) as metric_date,
        sum({{ metric_column }}) as daily_value
      from {{ table_name }}
      group by
        datediff(day, '1900-01-07', {{ timestamp_column }}) % 7,
        datetrunc(day, {{ timestamp_column }})
    ) as weekly_patterns
    group by day_of_week
  ) as ds on wp.day_of_week = ds.day_of_week
  where abs(wp.daily_value - ds.avg_value) / nullif(ds.std_value, 0) > 2
{% endmacro %}
