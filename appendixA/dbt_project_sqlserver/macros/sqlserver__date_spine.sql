{% macro sqlserver__date_spine(datepart, start_date, end_date) %}
    {#
        dbt_utils.date_spine の SQL Server 実装。

        なぜ差し替えが必要か:
          dbt_utils の既定実装（default__date_spine）は内部で
          `with rawdata as ( with p as (...) ... )` のように CTE を入れ子にする。
          PostgreSQL はこれを許すが、T-SQL は WITH 句をステートメント先頭にしか
          置けないため「キーワード 'with' 付近に不適切な構文があります」で落ちる。

        どう解決したか:
          SQL Server 2022 で追加された GENERATE_SERIES を使い、
          CTE を一切使わない単純な SELECT として連番を生成する。
          これなら呼び出し側の `with date_spine as ( ... )` の中に素直に収まる。

        注意:
          GENERATE_SERIES は SQL Server 2022(16.x) 以降でのみ利用できる。
          SQL Server 2019 以前や Azure SQL Edge を使う場合は、
          spt_values や数値表を使った実装に置き換えること。

        dbt_utils の仕様どおり、start_date は含み end_date は含まない
        （半開区間）。

        この差し替えは dbt_project.yml の dispatch 設定で有効になる。
    #}
    select dateadd(
        {{ datepart }},
        gs.value,
        {{ start_date }}
    ) as date_{{ datepart }}
    from generate_series(
        0,
        datediff({{ datepart }}, {{ start_date }}, {{ end_date }}) - 1
    ) as gs
{% endmacro %}
