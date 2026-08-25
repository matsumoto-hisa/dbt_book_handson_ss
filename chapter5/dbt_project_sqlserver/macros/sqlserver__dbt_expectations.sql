{#
    dbt_expectations の SQL Server 実装。

    なぜ必要か:
      dbt_expectations は「真偽値を列として SELECT し、WHERE で = true と比較する」
      作りになっている（default__truth_expression / default__expression_is_true）。
      T-SQL には真偽値型が無く、比較式をそのまま列にできないため、
      次の 2 点で必ず構文エラーになる。
        1. `( 1=1 and quantity >= 1 ) as expression`  ← 式を列にできない
        2. `where not(expression = true)`             ← true というリテラルが無い

    どう解決したか:
      式を case when ... then 1 else 0 end で BIT 相当の 0/1 に落とし、
      判定条件の "= true" / "= false" を "= 1" / "= 0" に読み替える。

      expression_is_true は expression_between をはじめ多くのテストの土台に
      なっているため、ここを差し替えるだけで
      expect_column_values_to_be_between / expect_column_mean_to_be_between
      など広い範囲のテストがそのまま動くようになる。

    この差し替えは dbt_project.yml の dispatch 設定で有効になる。
#}

{% macro sqlserver__truth_expression(expression) %}
    case when ({{ expression }}) then 1 else 0 end as expression
{% endmacro %}


{% macro sqlserver__expression_is_true(model, expression, test_condition, group_by_columns, row_condition) -%}
{#-
    test_condition は呼び出し側が "= true" / "= false" を渡してくる。
    T-SQL にその綴りは無いので 1 / 0 に読み替える。
    それ以外（"> 0" など）はそのまま通す。
-#}
{%- set normalized_condition = test_condition | trim -%}
{%- if normalized_condition | lower == "= true" -%}
    {%- set normalized_condition = "= 1" -%}
{%- elif normalized_condition | lower == "= false" -%}
    {%- set normalized_condition = "= 0" -%}
{%- endif -%}
with grouped_expression as (
    select
        {% if group_by_columns %}
        {% for group_by_column in group_by_columns -%}
        {{ group_by_column }} as col_{{ loop.index }},
        {% endfor -%}
        {% endif %}
        {{ dbt_expectations.truth_expression(expression) }}
    from {{ model }}
     {%- if row_condition %}
    where
        {{ row_condition }}
    {% endif %}
    {% if group_by_columns %}
    group by
    {% for group_by_column in group_by_columns -%}
        {{ group_by_column }}{% if not loop.last %},{% endif %}
    {% endfor %}
    {% endif %}

),
validation_errors as (

    select
        *
    from
        grouped_expression
    where
        not(expression {{ normalized_condition }})

)

select *
from validation_errors

{% endmacro -%}


{% macro sqlserver__test_expect_column_stdev_to_be_between(
                                                    model, column_name,
                                                    min_value,
                                                    max_value,
                                                    group_by,
                                                    row_condition,
                                                    strictly
                                                    ) %}
{#-
    dbt_expectations の既定実装は標準偏差を stddev() で求めるが、
    T-SQL の関数名は stdev()。それ以外のロジックは既定と同じ。
-#}
{% set expression %}
stdev({{ column_name }})
{% endset %}
{{ dbt_expectations.expression_between(model,
                                        expression=expression,
                                        min_value=min_value,
                                        max_value=max_value,
                                        group_by_columns=group_by,
                                        row_condition=row_condition,
                                        strictly=strictly
                                        ) }}
{% endmacro %}


{% macro sqlserver__type_timestamp() -%}
{#-
    dbt_expectations の既定は timestamp という型名を出すが、
    T-SQL に timestamp 型は存在する一方で意味がまったく違う
    （行バージョン管理用のバイナリ型であり、日時型ではない）。
    そのため cast(... as timestamp) は
    「データ型 date から timestamp への明示的な変換は許可されません」で失敗する。
    日時として扱いたいので datetime2 を返す。
-#}
    datetime2
{%- endmacro %}


{% macro sqlserver__type_datetime() -%}
    datetime2
{%- endmacro %}


{#-
    中央値・分位点の範囲判定を組み立てる共通実装。

    T-SQL の percentile_cont は解析関数で必ず OVER 句を要求し、
    集約関数としては使えない。そのため
    「distinct で 1 行に畳んでから範囲を判定する」形にしている。

    tests/generic/sqlserver_percentile_tests.sql から呼ばれる。
-#}
{% macro percentile_between_sql(
        model, column_name, quantile, min_value, max_value, group_by, row_condition, strictly) %}
{%- set strict_operator = "" if strictly else "=" -%}
with percentile_values as (
    select distinct
        {% if group_by %}
        {% for group_by_column in group_by -%}
        {{ group_by_column }} as col_{{ loop.index }},
        {% endfor -%}
        {% endif %}
        percentile_cont({{ quantile }}) within group (order by {{ column_name }})
            over({%- if group_by %}partition by {{ group_by | join(", ") }}{% endif -%})
            as percentile_value
    from {{ model }}
    {%- if row_condition %}
    where
        {{ row_condition }}
    {% endif %}
),
validation_errors as (
    select *
    from percentile_values
    where
        1 = 0
        {%- if min_value is not none %} or not (percentile_value >{{ strict_operator }} {{ min_value }}){% endif %}
        {%- if max_value is not none %} or not (percentile_value <{{ strict_operator }} {{ max_value }}){% endif %}
)

select * from validation_errors
{% endmacro %}
