# snowflake-six-market-data

Snowflake data engineering & RegTech analytics project built on **SIX Financial Information** datasets from the **Snowflake Marketplace** (*Sanctioned Securities Monitoring Service - Sample*).

## Pipeline & File Structure

1. **`sql/00_setup_db_and_grants.sql`** *(one-off)*
   - Least-privilege delegation: `ACCOUNTADMIN` grants `IMPORTED PRIVILEGES` on `SANCTIONED_SECURITIES_MONITORING` to `DEVOPS`.
   - Creates `SIX_MARKET_DATA` with `RAW` and `ANALYTICS` schemas under `DEVOPS`.

2. **`sql/01_ingest_raw.sql`**
   - Materializes the Marketplace Secure Views (`SSMS_GLOBAL_FFH_ETF_SAMPLE`, `SSMS_GLOBAL_INSTR_SAMPLE`) into owned tables in `SIX_MARKET_DATA.RAW`.

3. **`sql/02_pipeline_dynamic_tables.sql`**
   - `ANALYTICS.DT_SANCTIONED_INSTRUMENTS`: normalized instrument-level sanctions master data with `ACTIVE_JURISDICTIONS` array (`EU`, `US_SDN`, `US_NON_SDN`, `UN`, `UK`, `CH`, etc.).
   - `ANALYTICS.DT_ETF_LOOKTHROUGH_EXPOSURE`: fund/ETF look-through exposure (Levels 1–3) enriched with instrument-level rationale and confidence level.
   - `ANALYTICS.V_ETF_SANCTIONS_SUMMARY`: executive compliance view aggregating exposure weight and max look-through depth per `HOST_ISIN`.

4. **`sql/03_analytics_queries.sql`** *(SELECT-only)*
   - Ready-to-run compliance queries: ETF exposure summary, indirect multi-level look-through (`LOOK_THROUGH_LEVEL >= 2`), jurisdiction breakdown, and instrument rationale lookup.

5. **`sql/04_data_quality_checks.sql`**
   - Data quality assertions on key identifiers (`HOST_ISIN`, `COMPONENT_ISIN`, `ISIN`), weight bounds, and join coverage.

6. **`sql/05_finops_cost_checks.sql`**
   - FinOps monitoring: Dynamic Table refresh history, storage metrics (`ACTIVE` / `TIME_TRAVEL` / `FAILSAFE`), warehouse credit metering, and query cost/latency audit. Dynamic Tables are suspended after build to guarantee zero background compute cost.

> **Note:** No proprietary SIX data is committed to this repository; only SQL definitions and transformations are versioned.
