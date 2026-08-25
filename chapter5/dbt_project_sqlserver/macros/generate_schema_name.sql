{% macro generate_schema_name(custom_schema_name, node) -%}
    {#
        カスタムスキーマ名の解決方法を dbt の標準挙動に合わせる。

        なぜ必要か:
          dbt-postgres を含む多くのアダプタは、dbt_project.yml の +schema に
          書いた値をターゲットスキーマの「接尾辞」として扱い、
          analytics + marts_core → analytics_marts_core というスキーマを作る。
          ところが dbt-sqlserver の既定実装は接頭辞を付けず、
          marts_core をそのままスキーマ名として使う。

          そのままだと PostgreSQL 版と SQL Server 版でスキーマ名が食い違い、
          書籍本文や README のクエリがそのままでは動かなくなる。

        何をしているか:
          dbt 標準の generate_schema_name_for_env 相当のロジックを明示的に定義し、
          PostgreSQL 版と同じ analytics_<custom> というスキーマ名に揃えている。
    #}
    {%- set default_schema = target.schema -%}
    {%- if custom_schema_name is none -%}
        {{ default_schema }}
    {%- else -%}
        {{ default_schema }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
