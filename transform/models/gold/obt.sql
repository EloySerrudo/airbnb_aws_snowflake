-- Here it is the MDDP parameters configuration
-- 'Parameterized pipeline'. Se usan los nombres de las tablas con
-- Asteriscos, porque solo *, devuelve todas las columnas de todas las tablas
-- y en dbt run, no debe haber columnas repetidas.
{# Bookings drive the left joins. Listing and host keys must each match at most one row to preserve booking grain. #}
{% set configs = [
    {
        "table": "AIRBNB.silver.silver_bookings",
        "columns": [
            "silver_bookings.booking_id",
            "silver_bookings.booking_date",
            "silver_bookings.total_amount",
            "silver_bookings.booking_status",
            "silver_bookings.created_at AS book_created_at"
        ],
        "alias": "silver_bookings"
    },
    {
        "table": "AIRBNB.silver.silver_listings",
        "columns": [
            "silver_listings.listing_id",
            "silver_listings.property_type",
            "silver_listings.room_type",
            "silver_listings.city",
            "silver_listings.country",
            "silver_listings.accommodates",
            "silver_listings.bedrooms",
            "silver_listings.bathrooms",
            "silver_listings.price_per_night",
            "silver_listings.price_per_night_tag",
            "silver_listings.created_at AS listing_created_at"
        ],
        "alias": "silver_listings",
        "join_condition": "silver_bookings.listing_id = silver_listings.listing_id"
    },
    {
        "table": "AIRBNB.silver.silver_hosts",
        "columns": [
            "silver_hosts.host_id",
            "silver_hosts.host_name",
            "silver_hosts.host_since",
            "silver_hosts.is_superhost",
            "silver_hosts.response_rate",
            "silver_hosts.response_rate_quality",
            "silver_hosts.created_at AS host_created_at"
        ],
        "alias": "silver_hosts",
        "join_condition": "silver_listings.host_id = silver_hosts.host_id"
    }
] %}

SELECT 
    {% for config in configs %}
        {{ config['columns'] | join(', ') }}{% if not loop.last %},{% endif %}
    {% endfor %}
FROM
    {% for config in configs %}
        {% if loop.first %}
            {{ config['table'] }} AS {{ config['alias'] }}
        {% else %}
            LEFT JOIN {{ config['table'] }} AS {{ config['alias'] }}
            ON {{ config['join_condition'] }}
        {% endif %}
    {% endfor %}
-- Se usa ' | join(', ') ', porque los nombres de las columnas están en listas de cadenass
-- y necesitamos unirlas de nuevo.