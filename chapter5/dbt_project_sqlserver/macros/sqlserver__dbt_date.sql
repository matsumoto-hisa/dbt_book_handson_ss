{#
    dbt_date の SQL Server 実装。

    dbt_date には sqlserver__ の実装が 1 つも無く（PostgreSQL 用は 12 個ある）、
    既定実装は Snowflake 系の convert_timezone() 関数を前提にしている。
    T-SQL にその関数は無いため、AT TIME ZONE を使って書き直す。

    この差し替えは dbt_project.yml の dispatch 設定で有効になる。
#}

{% macro sqlserver__convert_timezone(column, target_tz, source_tz) -%}
{#-
    T-SQL の AT TIME ZONE は「タイムゾーン非依存の値に元のタイムゾーンを与える」→
    「目的のタイムゾーンへ変換する」の 2 段で書く。
    最終的に datetime2 へ戻すことで、既定実装（timestamp を返す）と型を揃える。

    タイムゾーン名は Windows 形式（'Tokyo Standard Time' など）である点に注意。
    Linux コンテナ上の SQL Server でも ICU 経由で IANA 名（'Asia/Tokyo'）を
    受け付けるが、Windows サーバへ持っていくと解決できない。
    そのため IANA 名を Windows 名へ読み替える対応表を持たせている。
-#}
{%- set tz_map = {
    "UTC": "UTC",
    "Asia/Tokyo": "Tokyo Standard Time",
    "America/New_York": "Eastern Standard Time",
    "Europe/London": "GMT Standard Time",
} -%}
{%- set source_windows_tz = tz_map.get(source_tz, source_tz) -%}
{%- set target_windows_tz = tz_map.get(target_tz, target_tz) -%}
    cast(
        cast({{ column }} as datetime2)
            at time zone '{{ source_windows_tz }}'
            at time zone '{{ target_windows_tz }}'
        as datetime2
    )
{%- endmacro %}
