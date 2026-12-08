{{ config(materialized = 'ephemeral') }}

{# Use the booking creation time as the snapshot clock, independently of when the listing or host was created. #}
WITH bookings as (
    SELECT
        booking_id,
        booking_date,
        booking_status,
        book_created_at AS created_at
    FROM
        {{ ref('obt') }}
)
SELECT * FROM bookings
