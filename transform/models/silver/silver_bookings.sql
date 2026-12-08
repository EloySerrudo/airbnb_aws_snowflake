{{
    config(
        materialized='incremental',
        unique_key='booking_id'     
    )
}}

{# Round the nightly subtotal before adding the two per-booking fees. #}
SELECT 
    booking_id,
    listing_id,
    booking_date,
    {{ multiply('nights_booked', 'booking_amount', 2) }} + service_fee + cleaning_fee AS total_amount,
    booking_status,
    created_at
FROM 
    {{ ref('bronze_bookings') }}
    