-- cortex_aisql_lab.sql
-- Hands-on examples for all 15 Snowflake Cortex AISQL functions.
-- Prerequisite: your role must have the SNOWFLAKE.CORTEX_USER database role
-- (e.g., GRANT DATABASE ROLE SNOWFLAKE.CORTEX_USER TO ROLE DEVOPS;).

USE ROLE DEVOPS;
USE WAREHOUSE COMPUTE_WH;
ALTER WAREHOUSE COMPUTE_WH RESUME IF SUSPENDED;

-- 0. Check which LLM models are enabled in your account/region (e.g., eu-central-2)
SHOW CORTEX BASE MODELS;

-- ============================================================================
-- PART 1: TEXT & TABLE QUERIES (using SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE)
-- ============================================================================

-- 1. AI_COMPLETE: general-purpose LLM completion
SELECT
  ISIN,
  INSTR_NAME,
  AI_COMPLETE(
    'llama3.1-8b',
    CONCAT('Explain in one short sentence why this instrument is sanctioned: ', COALESCE(SANCTIONS_RATIONALE, 'No rationale provided'))
  ) AS rationale_summary
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
LIMIT 5;

-- 2. AI_CLASSIFY: classify text into user-defined categories
SELECT
  ISIN,
  INSTR_NAME,
  SANCTIONS_RATIONALE,
  AI_CLASSIFY(
    COALESCE(SANCTIONS_RATIONALE, INSTR_NAME),
    ['Military / Defense', 'Energy / Oil & Gas', 'Financial / Banking', 'Sovereign / Government', 'Other']
  ) AS sector_classification
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
LIMIT 5;

-- 3. AI_FILTER: natural-language boolean filter in WHERE / SELECT / JOIN
SELECT
  ISIN,
  INSTR_NAME,
  NAME_DIRECT_ISSUER,
  SANCTIONS_RATIONALE
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
  AND AI_FILTER(PROMPT('Does this sanctions rationale mention ownership or control by a sanctioned parent? {0}', SANCTIONS_RATIONALE))
LIMIT 10;

-- 4. AI_AGG: multi-row text aggregation (not limited by single-prompt context window)
SELECT
  INSTRUMENT_TYPE,
  AI_AGG(
    SANCTIONS_RATIONALE,
    'Identify the top 3 recurring legal or ownership reasons cited across these sanctioned instruments.'
  ) AS aggregated_insights
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
GROUP BY INSTRUMENT_TYPE;

-- 5. AI_EMBED: generate a vector embedding for text (or a FILE image)
SELECT
  ISIN,
  INSTR_NAME,
  AI_EMBED('snowflake-arctic-embed-l-v2.0', COALESCE(SANCTIONS_RATIONALE, INSTR_NAME)) AS rationale_vector
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
LIMIT 3;

-- 6. AI_EXTRACT: extract structured fields from unstructured text
SELECT
  ISIN,
  SANCTIONS_RATIONALE,
  AI_EXTRACT(
    text => SANCTIONS_RATIONALE,
    responseFormat => {
      'sanctioning_authority': 'Which authority or jurisdiction imposed the sanction?',
      'primary_reason': 'What is the main reason (e.g. ownership, sector, direct listing)?'
    }
  ) AS extracted_fields
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
LIMIT 5;

-- 7. AI_SENTIMENT: overall and optional aspect-based sentiment
SELECT
  AI_SENTIMENT(
    'The new compliance pipeline is fast and accurate, although onboarding external data was slow.',
    ['speed', 'accuracy', 'onboarding']
  ) AS sentiment_result;

-- 8. AI_SUMMARIZE: single-row automatic summary of text (or a FILE document/image)
SELECT
  ISIN,
  SANCTIONS_RATIONALE,
  AI_SUMMARIZE(SANCTIONS_RATIONALE) AS short_summary
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
LIMIT 5;

-- 9. AI_SUMMARIZE_AGG: multi-row automatic summary across rows (bypasses context limit)
SELECT
  SANCTIONED,
  AI_SUMMARIZE_AGG(SANCTIONS_RATIONALE) AS overall_sanctions_summary
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
GROUP BY SANCTIONED;

-- 10. AI_SIMILARITY: cosine similarity (-1 to 1) between two texts (or two images)
SELECT
  ISIN,
  INSTR_NAME,
  AI_SIMILARITY(
    COALESCE(SANCTIONS_RATIONALE, INSTR_NAME),
    'Entity subject to EU and US sanctions due to majority ownership by a sanctioned parent bank.'
  ) AS similarity_score
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
ORDER BY similarity_score DESC
LIMIT 5;

-- 11. AI_REDACT: detect or mask PII in text ('redact' or 'detect' mode)
SELECT
  AI_REDACT(
    'Compliance officer Mario Rossi (mario.rossi@example.com, +41 44 555 0199) reviewed ISIN CH0012032048.'
  ) AS redacted_text;

-- 12. AI_TRANSLATE: translate text ('' auto-detects source language)
SELECT
  ISIN,
  SANCTIONS_RATIONALE AS original_en,
  AI_TRANSLATE(SANCTIONS_RATIONALE, 'en', 'it') AS translated_it
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
LIMIT 5;


-- ============================================================================
-- PART 2: STAGE FILE FUNCTIONS (require files uploaded to an internal/external stage)
-- ============================================================================

-- 13. AI_PARSE_DOCUMENT: extract text or layout/tables from PDFs/docs in a stage
-- SELECT
--   AI_PARSE_DOCUMENT(
--     TO_FILE('@MY_DB.MY_SCHEMA.MY_DOCS_STAGE', 'sanctions_notice.pdf'),
--     {'mode': 'LAYOUT', 'page_split': TRUE}
--   ) AS parsed_pdf;

-- 14. AI_TRANSCRIBE: transcribe audio/video in a stage with timestamps & speakers
-- SELECT
--   AI_TRANSCRIBE(
--     TO_FILE('@MY_DB.MY_SCHEMA.MY_AUDIO_STAGE', 'earnings_call.mp3'),
--     {'timestamp_granularity': 'speaker'}
--   ) AS transcript_json;

-- 15. AI_MULTI_EMBED: multimodal embeddings (text, image, audio, or video)
-- SELECT
--   AI_MULTI_EMBED(
--     'voyage-multimodal-3',
--     TO_FILE('@MY_DB.MY_SCHEMA.MY_MEDIA_STAGE', 'chart_snapshot.png')
--   ) AS multimodal_vectors;
