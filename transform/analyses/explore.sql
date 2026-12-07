SELECT *
FROM {{ ref('silver_bookings') }}
LIMIT 10;
