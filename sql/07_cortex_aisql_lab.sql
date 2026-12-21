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



-- ============================================================================
-- PART 3: AI_FUNCTION_EVALUATION & AI_FUNCTION_OPTIMIZATION
-- ============================================================================
-- Lifecycle:
--   1) CREATE AI FUNCTION (wraps a single AI_COMPLETE call)
--   2) CREATE & POPULATE a versioned SNOWFLAKE.ML.DATASET (tables/views are not accepted)
--   3) AI_FUNCTION_EVALUATION  -> measure quality against ground_truth
--   4) AI_FUNCTION_OPTIMIZATION -> auto-tune prompt & model (ultra-light budget for FinOps)
--   5) CREATE AI FUNCTION ... FROM EXPERIMENT -> promote winning candidate

-- Step 1: Create a custom AI Function (1 AI_COMPLETE call so the optimizer can tune it)
CREATE OR REPLACE AI FUNCTION SIX_MARKET_DATA.ANALYTICS.CLASSIFY_SANCTIONS_SECTOR(rationale VARCHAR)
RETURNS VARCHAR
AS $$
  SELECT AI_COMPLETE(
    'llama3.1-8b',
    CONCAT(
      'Classify the sanctions rationale into exactly ONE label: ',
      'Military, Energy, Financial, Sovereign, or Other. ',
      'Return ONLY the single label word, nothing else. Rationale: ',
      COALESCE(rationale, '')
    )
  )::VARCHAR
$$;

-- Quick sanity test on 5 rows
SELECT
  ISIN,
  SANCTIONS_RATIONALE,
  SIX_MARKET_DATA.ANALYTICS.CLASSIFY_SANCTIONS_SECTOR(SANCTIONS_RATIONALE) AS predicted_sector
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
LIMIT 5;

-- Step 2: Create a versioned Dataset with ground-truth labels
-- (In production, use 50-200 human-labeled rows; here we bootstrap a tiny labeled sample)
CREATE DATASET IF NOT EXISTS SIX_MARKET_DATA.ANALYTICS.SANCTIONS_EVAL_DS;

ALTER DATASET SIX_MARKET_DATA.ANALYTICS.SANCTIONS_EVAL_DS ADD VERSION 'v1'
  FROM (
    SELECT
      rationale,
      expected_sector
    FROM VALUES
      ('Entity provides weapons and military hardware to armed forces.', 'Military'),
      ('State-owned oil and gas extraction company subject to sectoral sanctions.', 'Energy'),
      ('Major commercial bank restricted from SWIFT and capital markets.', 'Financial'),
      ('Ministry of Finance sovereign debt issuance restriction.', 'Sovereign'),
      ('Owned >50% by a sanctioned state defense conglomerate.', 'Military'),
      ('Refinery and pipeline operator transporting crude oil.', 'Energy'),
      ('Investment fund controlled by a sanctioned credit institution.', 'Financial'),
      ('Central bank foreign reserve asset freeze.', 'Sovereign')
    AS t(rationale, expected_sector)
  );

-- Step 3: Evaluate baseline AI Function (AI_FUNCTION_EVALUATION)
CREATE OR REPLACE EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_EVAL
  TYPE = 'AI_FUNCTION_EVALUATION'
  FROM SPECIFICATION $$
    query_text: "SIX_MARKET_DATA.ANALYTICS.CLASSIFY_SANCTIONS_SECTOR(rationale)"
    metrics:
      - name: exact_match
    dataset:
      name: SIX_MARKET_DATA.ANALYTICS.SANCTIONS_EVAL_DS
      version: v1
      ground_truth: expected_sector
    evaluation:
      num_eval_runs: 1
  $$;

EXECUTE EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_EVAL;

-- Check async job status & scores (run after a few seconds)
SHOW RUNS IN EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_EVAL;
SHOW RUN METRICS IN EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_EVAL;

-- Step 4: Optimize prompt & model (AI_FUNCTION_OPTIMIZATION)
-- Uses GEPA + ultra-light budget (4-6 iterations) + cost_first to keep token spend minimal.
-- Check SHOW CORTEX BASE MODELS; to ensure candidate & reflection models exist in your region.
CREATE OR REPLACE EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_OPT
  TYPE = 'AI_FUNCTION_OPTIMIZATION'
  FROM SPECIFICATION $$
    function:
      function_name: "SIX_MARKET_DATA.ANALYTICS.CLASSIFY_SANCTIONS_SECTOR(VARCHAR)"
    metrics:
      - name: exact_match
    dataset:
      name: SIX_MARKET_DATA.ANALYTICS.SANCTIONS_EVAL_DS
      version: v1
      column_mapping:
        argument_mapping:
          rationale: rationale
      ground_truth: expected_sector
    optimization:
      models:
        - llama3.1-8b
      reflection_model: llama3.3-70b
      algorithm: gepa
      strategy: cost_first
      budget: ultra-light
  $$;

EXECUTE EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_OPT;

-- Compare SEED vs ITER_<N> quality and cost
SHOW RUNS IN EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_OPT;
SHOW RUN METRICS IN EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_OPT;

-- Step 5: Promote the best candidate (replace ITER_1 with the winning run from SHOW RUN METRICS)
-- CREATE OR REPLACE AI FUNCTION SIX_MARKET_DATA.ANALYTICS.CLASSIFY_SANCTIONS_SECTOR_OPT(rationale VARCHAR)
--   RETURNS VARCHAR
--   FROM EXPERIMENT SIX_MARKET_DATA.ANALYTICS.SANCTIONS_CLASSIFY_OPT
--   RUN ITER_1;



-- ============================================================================
-- PART 4: CORTEX AI DOCUMENTS PIPELINE (six-greenwich-market-data-study-2026.pdf)
-- ============================================================================
-- Prerequisite: upload `six-greenwich-market-data-study-2026.pdf` from Downloads
-- into SIX_MARKET_DATA.RAW.DOCS_STAGE via Snowsight (+ Files button).

-- Step 1: Create internal stage with Snowflake-managed SSE and Directory Table
CREATE STAGE IF NOT EXISTS SIX_MARKET_DATA.RAW.DOCS_STAGE
  ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
  DIRECTORY = (ENABLE = TRUE);

-- Run after uploading the PDF in Snowsight:
ALTER STAGE SIX_MARKET_DATA.RAW.DOCS_STAGE REFRESH;
SELECT * FROM DIRECTORY(@SIX_MARKET_DATA.RAW.DOCS_STAGE);

-- Step 2: AI_CLASSIFY — route document type before extraction
SELECT
  AI_CLASSIFY(
    TO_FILE('@SIX_MARKET_DATA.RAW.DOCS_STAGE', 'six-greenwich-market-data-study-2026.pdf'),
    ['Market Research Study', 'Sanctions Notice', 'Invoice', 'Legal Contract']
  ) AS doc_classification;

-- Step 3: AI_EXTRACT — extract structured fields + list with confidence scores
SELECT
  AI_EXTRACT(
    file => TO_FILE('@SIX_MARKET_DATA.RAW.DOCS_STAGE', 'six-greenwich-market-data-study-2026.pdf'),
    responseFormat => {
      'schema': {
        'type': 'object',
        'properties': {
          'title': {
            'description': 'What is the main title of the study?',
            'type': 'string'
          },
          'publisher': {
            'description': 'Which organizations published or sponsored this study?',
            'type': 'string'
          },
          'key_themes': {
            'description': 'What are the top 3-5 key themes or findings in the study?',
            'type': 'array'
          }
        }
      }
    },
    scores => TRUE
  ) AS extracted_study_json;

-- Step 4: AI_PARSE_DOCUMENT — parse layout/text (first 2 pages via FL_FILTER_PAGES for FinOps)
WITH parsed_doc AS (
  SELECT
    AI_PARSE_DOCUMENT(
      FL_FILTER_PAGES(
        TO_FILE('@SIX_MARKET_DATA.RAW.DOCS_STAGE', 'six-greenwich-market-data-study-2026.pdf'),
        [{'start': 1, 'end': 2}]
      ),
      {'mode': 'LAYOUT', 'page_split': TRUE}
    ) AS doc_json
),
combined_text AS (
  SELECT
    LISTAGG(p.value:content::VARCHAR, '\n\n') WITHIN GROUP (ORDER BY p.index) AS pages_text
  FROM parsed_doc,
  LATERAL FLATTEN(input => doc_json:pages) AS p
)
-- Step 5: Chain text AI functions (AI_SUMMARIZE, AI_TRANSLATE, AI_SENTIMENT)
SELECT
  pages_text,
  AI_SUMMARIZE(pages_text) AS summary_en,
  AI_TRANSLATE(AI_SUMMARIZE(pages_text), 'en', 'it') AS summary_it,
  AI_SENTIMENT(pages_text) AS doc_sentiment
FROM combined_text;



-- ============================================================================
-- PART 5: SNOWFLAKE DECISION (model => 'snowflake-decision', Jev-style)
-- ============================================================================
-- Returns structured probabilities & calibrated confidence (choice, score, noul).
-- Prerequisite: CORTEX_ENABLED_CROSS_REGION must be 'AWS_US', 'AWS_GLOBAL', or 'ANY_REGION'
-- (e.g., ALTER ACCOUNT SET CORTEX_ENABLED_CROSS_REGION = 'ANY_REGION';).

SELECT
  ISIN,
  INSTR_NAME,
  SANCTIONS_RATIONALE,
  AI_COMPLETE(
    model => 'snowflake-decision',
    prompt => TO_JSON({
      'state': SANCTIONS_RATIONALE,
      'questions': {
        'sanction_driver': {
          'type': 'choice',
          'instructions': 'What is the primary driver of the sanction?',
          'criteria': {
            'direct_listing': 'Entity is directly named on a sanctions list',
            'ownership_50pct': 'Sanctioned via >50% ownership/control by a sanctioned parent',
            'sectoral': 'Restricted due to industry sector (e.g., defense, energy, finance)',
            'other': 'Unclear or another reason'
          }
        },
        'review_urgency': {
          'type': 'score',
          'instructions': 'Compliance review urgency',
          'criteria': ['Low', 'Medium', 'High']
        },
        'mentions_parent': {
          'type': 'noul',
          'instructions': 'Text explicitly mentions a parent company or controlling entity'
        }
      }
    })
  ) AS decision_json
FROM SIX_MARKET_DATA.RAW.SSMS_GLOBAL_INSTR_SAMPLE
WHERE SANCTIONS_RATIONALE IS NOT NULL
LIMIT 5;



-- ============================================================================
-- PART 6: FINE-TUNING arctic-extract (CUSTOM DOCUMENT EXTRACTION MODEL)
-- ============================================================================
-- Reference template (commented out to avoid accidental training spend).
-- Requirements: >= 20 labeled PDFs recommended; available natively in
-- AWS Oregon (us-west-2), AWS Frankfurt (eu-central-1), or Azure East US 2.

-- 1. Table holding (FILE, Prompt JSON, Expected Response JSON)
-- CREATE OR REPLACE TABLE SIX_MARKET_DATA.ANALYTICS.ARCTIC_EXTRACT_TRAIN_RAW (
--   f FILE,
--   p VARCHAR,
--   r VARCHAR
-- );
--
-- INSERT INTO SIX_MARKET_DATA.ANALYTICS.ARCTIC_EXTRACT_TRAIN_RAW (f, p, r)
-- SELECT
--   TO_FILE('@SIX_MARKET_DATA.RAW.DOCS_STAGE', 'six-greenwich-market-data-study-2026.pdf'),
--   '{"title": "What is the main title?", "year": "What year was the study published?"}',
--   '{"title": "SIX Greenwich Market Data Study", "year": "2026"}';

-- 2. Build a versioned SNOWFLAKE.ML.DATASET with (file, prompt, response)
-- CREATE OR REPLACE DATASET SIX_MARKET_DATA.ANALYTICS.ARCTIC_EXTRACT_TRAIN_DS;
--
-- ALTER DATASET SIX_MARKET_DATA.ANALYTICS.ARCTIC_EXTRACT_TRAIN_DS ADD VERSION 'v1'
--   FROM (
--     SELECT
--       FL_GET_STAGE(f) || '/' || FL_GET_RELATIVE_PATH(f) AS "file",
--       p AS "prompt",
--       r AS "response"
--     FROM SIX_MARKET_DATA.ANALYTICS.ARCTIC_EXTRACT_TRAIN_RAW
--   );

-- 3. Launch fine-tuning job (optional max_epochs: 2..10)
-- SELECT SNOWFLAKE.CORTEX.FINETUNE(
--   'CREATE',
--   '@SIX_MARKET_DATA.ANALYTICS.SIX_ARCTIC_EXTRACT_TUNED',
--   'arctic-extract',
--   'snow://dataset/SIX_MARKET_DATA.ANALYTICS.ARCTIC_EXTRACT_TRAIN_DS/versions/v1',
--   NULL,
--   '{"max_epochs": 3}'
-- );

-- 4. Monitor job status (pass job ID returned above)
-- SELECT SNOWFLAKE.CORTEX.FINETUNE('DESCRIBE', '<job_id>');

-- 5. Run inference with the fine-tuned model
-- SELECT AI_EXTRACT(
--   model => 'SIX_MARKET_DATA.ANALYTICS.SIX_ARCTIC_EXTRACT_TUNED',
--   file => TO_FILE('@SIX_MARKET_DATA.RAW.DOCS_STAGE', 'new_study.pdf'),
--   scores => TRUE
-- );
