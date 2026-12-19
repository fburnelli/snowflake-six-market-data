-- models/staging/stg_six__sanctioned_instruments.sql
-- Staging view over RAW instrument sanctions data.
-- Materialized as a view (default from dbt_project.yml).

SELECT
    ISIN,
    CH_VALOR,
    INSTR_NAME,
    INSTRUMENT_TYPE,
    SANCTIONS_RELEVANT_ASSET_CLASS,
    DENOMINATION_CURRENCY,
    ACTIVE_FLAG,
    NAME_DIRECT_ISSUER,
    SANCTIONED_PARENT_ENTITY,
    UNDERLYING_OBLIGOR,
    OBLIGOR_ROLE,
    SANCTIONED,
    CONFIDENCE_LEVEL,
    SANCTION_FLAG_CHANGED,
    REASON_FOR_CHANGE,
    SANCTIONS_RATIONALE,
    ARRAY_CONSTRUCT_COMPACT(
        IFF(COALESCE(EU, '') <> '' AND UPPER(EU) NOT IN ('N', 'NO', 'FALSE', '0'), 'EU', NULL),
        IFF(COALESCE(US_SDN, '') <> '' AND UPPER(US_SDN) NOT IN ('N', 'NO', 'FALSE', '0'), 'US_SDN', NULL),
        IFF(COALESCE(US_NON_SDN, '') <> '' AND UPPER(US_NON_SDN) NOT IN ('N', 'NO', 'FALSE', '0'), 'US_NON_SDN', NULL),
        IFF(COALESCE(UN, '') <> '' AND UPPER(UN) NOT IN ('N', 'NO', 'FALSE', '0'), 'UN', NULL),
        IFF(COALESCE(UK, '') <> '' AND UPPER(UK) NOT IN ('N', 'NO', 'FALSE', '0'), 'UK', NULL),
        IFF(COALESCE(CH, '') <> '' AND UPPER(CH) NOT IN ('N', 'NO', 'FALSE', '0'), 'CH', NULL),
        IFF(COALESCE(HK, '') <> '' AND UPPER(HK) NOT IN ('N', 'NO', 'FALSE', '0'), 'HK', NULL),
        IFF(COALESCE(CA, '') <> '' AND UPPER(CA) NOT IN ('N', 'NO', 'FALSE', '0'), 'CA', NULL),
        IFF(COALESCE(AU, '') <> '' AND UPPER(AU) NOT IN ('N', 'NO', 'FALSE', '0'), 'AU', NULL),
        IFF(COALESCE(SG, '') <> '' AND UPPER(SG) NOT IN ('N', 'NO', 'FALSE', '0'), 'SG', NULL),
        IFF(COALESCE(JP, '') <> '' AND UPPER(JP) NOT IN ('N', 'NO', 'FALSE', '0'), 'JP', NULL)
    ) AS ACTIVE_JURISDICTIONS,
    PROCESSING_DATE
FROM {{ source('six_raw', 'ssms_global_instr_sample') }}
