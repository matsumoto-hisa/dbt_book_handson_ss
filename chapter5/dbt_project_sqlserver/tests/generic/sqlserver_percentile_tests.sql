{#
    中央値・分位点の範囲テスト（SQL Server 版）

    なぜ dbt_expectations のものを使わないか:
      dbt_expectations.expect_column_median_to_be_between と
      expect_column_quantile_values_to_be_between は
      percentile_cont を「集約関数」として使う前提で書かれている。
      T-SQL の percentile_cont は解析関数で必ず OVER 句を要求するため、
      集約の文脈では
        「関数 'percentile_cont' には OVER 句が必要です」
      あるいは
        「ウィンドウ関数は、別のウィンドウ関数または集計のコンテキストでは使用できません」
      で必ず失敗する。

      これらは adapter.dispatch を経由しない {% raw %}{% test %}{% endraw %} 定義なので、
      sqlserver__ 実装を足しても差し替わらない。そのため本プロジェクト側に
      同じ意味のテストを用意し、models.yml からはこちらを参照している。

    使い方（models.yml）:
      - expect_column_median_between:
          arguments: { min_value: 10.0, max_value: 70.0 }
      - expect_column_quantile_between:
          arguments: { quantile: 0.95, min_value: 100, max_value: 50000 }
#}

{% test expect_column_median_between(model, column_name, min_value=None, max_value=None,
                                     group_by=None, row_condition=None, strictly=False) %}
{{ zakkamall_data_quality.percentile_between_sql(
       model, column_name, 0.5, min_value, max_value, group_by, row_condition, strictly) }}
{% endtest %}


{% test expect_column_quantile_between(model, column_name, quantile, min_value=None, max_value=None,
                                       group_by=None, row_condition=None, strictly=False) %}
{{ zakkamall_data_quality.percentile_between_sql(
       model, column_name, quantile, min_value, max_value, group_by, row_condition, strictly) }}
{% endtest %}
