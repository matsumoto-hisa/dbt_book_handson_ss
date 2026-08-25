-- 本書独自の current_date ラッパーマクロ（SQL Server 版）
--
-- モデル内で {{ book_current_date() }} を使用することで、Unit Test 時に
-- overrides 機能で日付を固定できます（通常実行時はデータベースの現在日付を返します）。
--
-- T-SQL に CURRENT_DATE は無いため、CAST(SYSDATETIME() AS DATE) を使う。
{% macro book_current_date() %}
  CAST(SYSDATETIME() AS DATE)
{% endmacro %}
