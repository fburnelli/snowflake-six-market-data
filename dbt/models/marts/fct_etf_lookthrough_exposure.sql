-- models/marts/fct_etf_lookthrough_exposure.sql
-- Enriched ETF look-through exposure materialized as a Snowflake Dynamic Table.
-- Snowflake automatically manages incremental/full refreshes based on target_lag.

{{
    config(
        materialized='dynamic_table',
        snowflake_warehouse='COMPUTE_WH',
        target_lag='1 day',
        refresh_mode='AUTO',
        initialize='ON_CREATE'
    )
}}

SELECT
    e.HOST_ISIN,
    e.HOST_CH,
    e.HOST_DESCRIPTION,
    e.HOST_ISSUER_SHORTNAME,
    e.HOST_DENOMINATION_CURRENCY,
    e.HOST_PORTFOLIO_DATE,
    e.HOST_ACTIVE_FLAG,
    e.LOOK_THROUGH_LEVEL,
    e.LEVEL_2_COMPONENT_FUND_ISIN,
    e.LEVEL_2_COMPONENT_FUND_DESCRIPTION,
    e.LEVEL_3_COMPONENT_FUND_ISIN,
    e.LEVEL_3_COMPONENT_FUND_DESCRIPTION,
    e.COMPONENT_ISIN,
    e.COMPONENT_CH_VALOR,
    e.COMPONENT_DESCRIPTION,
    e.COMPONENT_INSTRUMENT_TYPE,
    e.COMPONENT_ENTITY_NAME,
    e.COMPONENT_OBLIGOR_ROLE,
    e.COMPONENT_SANCTIONED,
    e.COMPONENT_WEIGHT,
    e.COMPONENT_AGGREGATE_MARKET_VALUE_WEIGHT_IN_HOST,
    e.COMPONENT_EU,
    e.COMPONENT_US_SDN,
    e.COMPONENT_US_NON_SDN,
    e.COMPONENT_UN,
    e.COMPONENT_UK,
    e.COMPONENT_CH,
    i.SANCTIONED_PARENT_ENTITY,
    i.CONFIDENCE_LEVEL,
    i.SANCTIONS_RATIONALE,
    e.STATUS,
    e.REASON_FOR_CHANGE,
    e.PROCESSING_DATE
FROM {{ ref('stg_six__etf_holdings') }} AS e
LEFT JOIN {{ ref('stg_six__sanctioned_instruments') }} AS i
    ON e.COMPONENT_ISIN = i.ISIN
