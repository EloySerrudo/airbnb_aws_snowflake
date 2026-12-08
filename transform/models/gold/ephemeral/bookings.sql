{{ config(materialized = 'ephemeral') }}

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
