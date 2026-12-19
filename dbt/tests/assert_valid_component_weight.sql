-- tests/assert_valid_component_weight.sql
-- Singular dbt test: fails if any ETF component weight falls outside [0, 100].
-- In dbt, a singular test passes when the query returns 0 rows.

SELECT
    HOST_ISIN,
    COMPONENT_ISIN,
    COMPONENT_WEIGHT
FROM {{ ref('fct_etf_lookthrough_exposure') }}
WHERE COMPONENT_WEIGHT < 0
   OR COMPONENT_WEIGHT > 100
