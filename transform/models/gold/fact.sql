{% set configs = [
    {
        "table": "AIRBNB.gold.obt",
        "columns": ["gold_obt.booking_id", 
                    "gold_obt.listing_id", 
                    "gold_obt.host_id", 
                    "gold_obt.total_amount", 
                    "gold_obt.accommodates", 
                    "gold_obt.bedrooms", 
                    "gold_obt.bathrooms", 
                    "gold_obt.price_per_night", 
                    "gold_obt.response_rate"
        ],
        "alias": "gold_obt"
    },
    {
        "table": "AIRBNB.gold.dim_bookings",
        "alias": "dim_bookings"
    },
    {
        "table": "AIRBNB.gold.dim_listings",
        "alias": "dim_listings"
    },
    {
        "table": "AIRBNB.gold.dim_hosts",
        "alias": "dim_hosts"
    }
] %}

{# Only the OBT supplies rows. Listing capacity and host response rate repeat across bookings. #}
SELECT
    {{ configs[0]['columns'] | join(', ') }}
FROM
    {{ configs[0]['table'] }} AS {{ configs[0]['alias'] }}
