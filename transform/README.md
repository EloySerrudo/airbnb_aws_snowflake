# Building the Airbnb models with dbt

The project reads three Snowflake staging tables and writes to `AIRBNB.BRONZE`, `AIRBNB.SILVER` and `AIRBNB.GOLD`. Schema names come from the [schema naming macro](macros/generate_schema_name.sql). The [root README](../README.md) gives the analytical use case and a query against the finished OBT.

## Source contract

Complete the [S3-to-staging load](../README.md#load-the-sample-data) before the first dbt run. The [Snowflake DDL](../snowflake/01_create_staging_tables.sql) defines the column types and order. The [dbt source declaration](models/sources/sources.yml) maps these three physical tables to the logical source `staging`. The enrichment joins assume unique listing and host IDs.

| Table | Columns used by the pipeline |
| --- | --- |
| `BOOKINGS` | `booking_id`, `listing_id`, `booking_date`, `nights_booked`, `booking_amount`, `cleaning_fee`, `service_fee`, `booking_status`, `created_at` |
| `LISTINGS` | `listing_id`, `host_id`, `property_type`, `room_type`, `city`, `country`, `accommodates`, `bedrooms`, `bathrooms`, `price_per_night`, `created_at` |
| `HOSTS` | `host_id`, `host_name`, `host_since`, `is_superhost`, `response_rate`, `created_at` |

## Run from a fresh clone

Use Python 3.12 and uv. Configure a Snowflake target in `~/.dbt/profiles.yml` under the profile name `airbnb_aws_snowflake`. Set the database to `AIRBNB` and supply your own account, authentication, role, warehouse and default schema. The role needs to read staging, use the warehouse and create or update the target relations. Run these commands **from the repository root**. The dependency-only install is sufficient for the dbt project.

```bash
uv sync --locked --no-install-project
uv run --no-sync dbt debug --project-dir transform
uv run --no-sync dbt run --project-dir transform --select path:models/bronze
uv run --no-sync dbt run --project-dir transform --select path:models/silver
uv run --no-sync dbt run --project-dir transform --select obt
uv run --no-sync dbt run --project-dir transform --select fact
uv run --no-sync dbt snapshot --project-dir transform
uv run --no-sync dbt test --project-dir transform
```

Follow this order, because the [OBT](models/gold/obt.sql) uses fully qualified Silver table names. The [fact model](models/gold/fact.sql) also reads its input by physical name. These references are invisible to dbt's dependency graph. On an empty warehouse the relations must exist before their consumers run. On subsequent runs, the same order keeps Gold from reading the previous version of Silver or the OBT.

## Materialization and grain

| Models | Materialization | Behavior |
| --- | --- | --- |
| `bronze_bookings`, `bronze_listings`, `bronze_hosts` | Incremental insert | Each table first copies its source, then accepts rows with `created_at > max(created_at)` in its own target. Late arrivals at or below the watermark and edits retaining the original creation time can be missed. |
| `silver_bookings`, `silver_listings`, `silver_hosts` | Incremental merge | The queries reread Bronze and merge on the entity ID. Bookings calculate `round(nights_booked * booking_amount, 2) + service_fee + cleaning_fee`. Listings derive a price band. Hosts retain the numeric response rate alongside a quality band. |
| `obt` | Table | Bookings are left-joined to listings and then to hosts. The intended grain is one row per booking. A missing match leaves descriptive fields null, while a repeated lookup key can multiply rows. |
| `fact` | Table | Projects booking, listing and host IDs, the booking amount, and numeric listing and host attributes. Capacity and response rate repeat across reservations. |
| `bookings`, `listings`, `hosts` under `gold/ephemeral/` | Ephemeral | dbt inlines these projections of the OBT into the dimension snapshots. Only entities represented in bookings can reach the snapshots through this path. |
| `dim_bookings`, `dim_listings`, `dim_hosts` | Timestamp snapshot | Tracks versions by entity ID with `created_at` as the change clock. A later edit with the same creation timestamp can go undetected. Listing and host projections can contain repeated IDs because they inherit the booking grain. |

The Jinja configuration in `obt.sql` lists each relation, alias, column projection and join condition. The first entry drives the query. Each subsequent entry adds a left join. Explicit aliases keep the three creation timestamps distinct for downstream snapshots.

## Validate the result

The [singular source test](tests/source_tests.sql) returns one row for each staging booking with `booking_amount < 51`. Its configured severity is `warn`. It checks the input amount before fees, so a warning does not directly indicate an invalid final booking total.

Use this additional read-only diagnostic before aggregating Gold. An empty result means that all booking IDs present in the OBT are non-null and occur once. To check completeness as well, compare the set of IDs against `AIRBNB.SILVER.SILVER_BOOKINGS`.

```sql
SELECT booking_id, COUNT(*) AS rows_per_booking
FROM AIRBNB.GOLD.OBT
GROUP BY booking_id
HAVING booking_id IS NULL OR COUNT(*) > 1;
```
