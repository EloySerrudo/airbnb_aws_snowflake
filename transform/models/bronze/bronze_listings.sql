{{ config(materialized='incremental') }}

SELECT *
FROM  {{ source('staging', 'listings') }}
{# This watermark admits newly created listings. An edit that keeps its original creation time falls outside the filter. #}
{% if is_incremental() %}
WHERE CREATED_AT > (
    SELECT COALESCE(MAX(CREATED_AT), '1900-01-01')
    FROM {{ this }} -- Se usa esto en lugar de ref("bronze_...") porque usando dbt run, se espera esto
)
{% endif %}
