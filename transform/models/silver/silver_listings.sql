{{ config(materialized='incremental', unique_key='listing_id') }}

{# Keep the nightly price for calculations and derive a separate band for grouping listings. #}
SELECT
    listing_id,
    host_id,
    property_type,
    room_type,
    city,
    country,
    accommodates,
    bedrooms,
    bathrooms,
    price_per_night,
    {{ tag('price_per_night') }} AS price_per_night_tag,
    created_at
FROM {{ ref('bronze_listings') }}
