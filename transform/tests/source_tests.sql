{{ config(severity='warn') }}

{# Each returned row flags one staging reservation below the booking-amount threshold, before fees are added. #}
SELECT 
    1
FROM 
    {{ source('staging','bookings') }}
WHERE 
    booking_amount < 51
