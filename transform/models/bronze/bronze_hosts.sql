{{ config(materialized='incremental') }}

SELECT *
FROM  {{ source('staging', 'hosts') }}
{# The cutoff belongs to the host table itself, so host arrivals can progress independently of bookings. #}
{% if is_incremental() %}
WHERE CREATED_AT > (
    SELECT COALESCE(MAX(CREATED_AT), '1900-01-01') 
    FROM {{ this }} -- Se usa esto en lugar de ref("bronze_...") porque usando dbt run, se espera esto
)
{% endif %}
