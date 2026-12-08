{{ config(materialized='incremental') }}

SELECT *
FROM  {{ source('staging', 'bookings') }}
{# New reservations must arrive with a creation time later than the last loaded batch. #}
{% if is_incremental() %}
WHERE CREATED_AT > (
    SELECT COALESCE(MAX(CREATED_AT), '1900-01-01') 
    FROM {{ this }} -- Se usa esto en lugar de ref("bronze_...") porque usando dbt run, se espera esto
)
{% endif %}
