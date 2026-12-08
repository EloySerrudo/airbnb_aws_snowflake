# Airbnb booking analytics on Snowflake

This project follows a reservation from CSV files in Amazon S3 to two analytical tables in Snowflake. The wide table connects each booking to its listing and host. The fact table exposes the booking amount alongside listing and host attributes. Together they support questions such as *How much was booked in each city, and how does that amount vary by booking status?*

## Follow a booking

| Layer | What happens to a reservation |
| --- | --- |
| Source and staging | The [synthetic source CSVs](data/raw/) are uploaded to S3. Snowflake loads each file into its corresponding table in `AIRBNB.STAGING` through a named external stage. |
| Bronze | Each source has its own incremental table and creation-time watermark. |
| Silver | A keyed merge maintains transformed records. For a booking, the nightly subtotal is rounded before service and cleaning fees are added. |
| Gold | Two left joins enrich the reservation with listing and host details. The resulting one big table (OBT) supplies a narrower fact table and three timestamp-based dimension snapshots. |

## Load the sample data

Use a Snowflake warehouse, an S3 bucket and a Snowflake storage integration with read access to the chosen S3 prefix. The SQL scripts assume that the `AIRBNB` database and its `STAGING` schema already exist.

1. Upload [hosts.csv](data/raw/hosts.csv), [listings.csv](data/raw/listings.csv) and [bookings.csv](data/raw/bookings.csv) directly under the same S3 prefix. Preserve the lowercase filenames used by the load script.
2. In a Snowflake worksheet, select your warehouse and run `USE SCHEMA AIRBNB.STAGING;`. Then run [01_create_staging_tables.sql](snowflake/01_create_staging_tables.sql). Its table names resolve in the active schema. **Rerunning this DDL replaces all three tables and clears their contents.**
3. In [02_create_s3_stage.sql](snowflake/02_create_s3_stage.sql), substitute your S3 prefix and integration name for the two placeholders, then run the script. Use `LIST @AIRBNB.STAGING.SNOWSTAGE;` to confirm the stage sees all three filenames. If the stage already exists, the script retains its current configuration.
4. Run [03_load_staging.sql](snowflake/03_load_staging.sql). For a fresh load of the bundled files, compare the rows loaded by each `COPY INTO` with the counts below. Then follow the [dbt build guide](transform/README.md).

| Staging table | Rows in the bundled CSV |
| --- | ---: |
| `HOSTS` | 200 |
| `LISTINGS` | 500 |
| `BOOKINGS` | 5,000 |

## A question the model can answer

The booking status is a useful grouping key because the data can include reservations at different stages. The following query reports booked amounts by status and city. The amount measures booking value. Payment collection is outside the source contract.

```sql
SELECT
    city,
    booking_status,
    COUNT(DISTINCT booking_id) AS bookings,
    SUM(total_amount) AS booked_amount
FROM AIRBNB.GOLD.OBT
GROUP BY city, booking_status
ORDER BY booked_amount DESC;
```

The sum assumes one row per booking after enrichment. The [dbt guide](transform/README.md) includes a grain check and the build order for a clean warehouse.

## Inspect the implementation

- [Booking transformation](transform/models/silver/silver_bookings.sql) — the amount calculation and the key used to merge reservations.
- [Metadata-driven OBT](transform/models/gold/obt.sql) — one Jinja configuration defines the projections, aliases and join predicates.
- [Host snapshot](transform/snapshots/dim_hosts.yml) — an example of tracking attribute history and the importance of choosing a change timestamp.

## Recorded run

A local dbt run reported 5,000 rows in both Gold tables and completed six incremental models, two table models and three snapshots. A separate source test returned one warning for a booking amount below 51. These figures describe the recorded run. The grain check in the guide tests booking-key uniqueness directly.

The project uses Python 3.12, uv, dbt Core and the Snowflake adapter. See the [transformation guide](transform/README.md) for the source contract, setup and commands.
