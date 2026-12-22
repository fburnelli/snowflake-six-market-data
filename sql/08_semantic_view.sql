-- 08_semantic_view.sql
-- Native Snowflake Semantic View for SIX Sanctions & ETF Look-Through Compliance.
-- Prerequisite: 02_pipeline_dynamic_tables.sql has created DT_SANCTIONED_INSTRUMENTS
-- and DT_ETF_LOOKTHROUGH_EXPOSURE in SIX_MARKET_DATA.ANALYTICS.

USE ROLE DEVOPS;
USE WAREHOUSE COMPUTE_WH;
ALTER WAREHOUSE COMPUTE_WH RESUME IF SUSPENDED;
USE DATABASE SIX_MARKET_DATA;
USE SCHEMA ANALYTICS;

CREATE OR REPLACE SEMANTIC VIEW SIX_MARKET_DATA.ANALYTICS.SV_SANCTIONS_COMPLIANCE

  TABLES (
    instruments AS SIX_MARKET_DATA.ANALYTICS.DT_SANCTIONED_INSTRUMENTS
      PRIMARY KEY (ISIN)
      COMMENT = 'Master table of sanctioned financial instruments and issuer rationale',

    exposures AS SIX_MARKET_DATA.ANALYTICS.DT_ETF_LOOKTHROUGH_EXPOSURE
      PRIMARY KEY (HOST_ISIN, COMPONENT_ISIN, LOOK_THROUGH_LEVEL)
      COMMENT = 'ETF and fund look-through holdings exposed to sanctioned components'
  )

  RELATIONSHIPS (
    exposures_to_instruments AS
      exposures (COMPONENT_ISIN) REFERENCES instruments (ISIN)
  )

  FACTS (
    exposures.component_weight AS exposures.COMPONENT_WEIGHT
      COMMENT = 'Direct weight of the component within its immediate fund level',

    exposures.aggregate_weight_in_host AS exposures.COMPONENT_AGGREGATE_MARKET_VALUE_WEIGHT_IN_HOST
      COMMENT = 'Aggregate look-through market value weight of the sanctioned component inside the host ETF'
  )

  DIMENSIONS (
    instruments.isin AS instruments.ISIN
      WITH SYNONYMS = ('instrument_isin', 'security_id')
      COMMENT = 'ISIN identifier of the sanctioned instrument',

    instruments.instrument_name AS instruments.INSTR_NAME
      WITH SYNONYMS = ('security_name', 'bond_name', 'equity_name')
      COMMENT = 'Name of the sanctioned financial instrument',

    instruments.instrument_type AS instruments.INSTRUMENT_TYPE
      COMMENT = 'Asset or instrument type (e.g., Equity, Bond)',

    instruments.direct_issuer AS instruments.NAME_DIRECT_ISSUER
      WITH SYNONYMS = ('issuer', 'issuer_name')
      COMMENT = 'Direct legal issuer of the instrument',

    instruments.sanctioned_parent AS instruments.SANCTIONED_PARENT_ENTITY
      WITH SYNONYMS = ('parent_entity', 'sanctioned_group')
      COMMENT = 'Ultimate sanctioned parent entity',

    instruments.confidence_level AS instruments.CONFIDENCE_LEVEL
      COMMENT = 'Sanctions attribution confidence level',

    exposures.host_isin AS exposures.HOST_ISIN
      WITH SYNONYMS = ('etf_isin', 'fund_isin')
      COMMENT = 'ISIN of the host ETF or fund',

    exposures.host_description AS exposures.HOST_DESCRIPTION
      WITH SYNONYMS = ('etf_name', 'fund_name')
      COMMENT = 'Description/name of the host ETF or fund',

    exposures.host_issuer AS exposures.HOST_ISSUER_SHORTNAME
      WITH SYNONYMS = ('etf_provider', 'asset_manager')
      COMMENT = 'Short name of the host ETF issuer',

    exposures.host_currency AS exposures.HOST_DENOMINATION_CURRENCY
      COMMENT = 'Denomination currency of the host ETF',

    exposures.portfolio_date AS exposures.HOST_PORTFOLIO_DATE
      COMMENT = 'Portfolio holdings snapshot date',

    exposures.look_through_level AS exposures.LOOK_THROUGH_LEVEL
      COMMENT = 'Look-through nesting depth (1 = direct, 2/3 = indirect via sub-funds)',

    exposures.component_sanctioned AS exposures.COMPONENT_SANCTIONED
      COMMENT = 'Flag indicating whether the component is sanctioned',

    exposures.eu_sanctioned AS exposures.COMPONENT_EU
      COMMENT = 'EU sanctions regime flag',

    exposures.us_sdn_sanctioned AS exposures.COMPONENT_US_SDN
      COMMENT = 'US OFAC SDN sanctions regime flag',

    exposures.uk_sanctioned AS exposures.COMPONENT_UK
      COMMENT = 'UK sanctions regime flag',

    exposures.ch_sanctioned AS exposures.COMPONENT_CH
      COMMENT = 'Swiss SECO sanctions regime flag'
  )

  METRICS (
    exposures.total_aggregate_weight AS SUM(COALESCE(exposures.aggregate_weight_in_host, 0))
      WITH SYNONYMS = ('total_exposure_weight', 'etf_sanction_exposure')
      COMMENT = 'Total look-through weight exposed to sanctioned components in the host ETF',

    exposures.exposed_holdings_count AS COUNT(exposures.COMPONENT_ISIN)
      COMMENT = 'Number of exposed component holding rows',

    exposures.distinct_sanctioned_isins AS COUNT(DISTINCT exposures.COMPONENT_ISIN)
      COMMENT = 'Count of distinct sanctioned component ISINs',

    instruments.sanctioned_instrument_count AS COUNT(DISTINCT instruments.ISIN)
      COMMENT = 'Count of distinct sanctioned instruments'
  )

  COMMENT = 'Governed semantic view for SIX Sanctions and ETF Look-Through Compliance';

-- =============================================================================
-- Verification & Sample Queries
-- =============================================================================
SHOW SEMANTIC VIEWS IN SCHEMA SIX_MARKET_DATA.ANALYTICS;

-- Example query using SEMANTIC_VIEW()
SELECT *
FROM SEMANTIC_VIEW(
  SIX_MARKET_DATA.ANALYTICS.SV_SANCTIONS_COMPLIANCE
  DIMENSIONS
    exposures.host_isin,
    exposures.host_description,
    exposures.host_issuer
  METRICS
    exposures.total_aggregate_weight,
    exposures.distinct_sanctioned_isins
)
ORDER BY total_aggregate_weight DESC
LIMIT 10;
DESCRIBE SEMANTIC VIEW SV_SANCTIONS_COMPLIANCE;