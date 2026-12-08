{{ config(materialized = 'ephemeral') }}

{# The booking-based OBT includes only booked listings and can repeat a listing across reservations. #}
WITH listings as (
    SELECT
        listing_id,
        property_type,
        room_type,
        city,
        country,
        price_per_night_tag,
        listing_created_at AS created_at
    FROM
        {{ ref('obt') }}
)
SELECT * FROM listings
