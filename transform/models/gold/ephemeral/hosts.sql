{{ config(materialized = 'ephemeral') }}

{# The snapshot reads one host projection per booking, so a host with repeat bookings can appear multiple times. #}
WITH hosts as (
    SELECT
        host_id,
        host_name,
        host_since,
        is_superhost,
        response_rate_quality,
        host_created_at AS created_at
    FROM
        {{ ref('obt') }}
)
SELECT * FROM hosts
