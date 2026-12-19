-- 06_run_dbt_project.sql
-- Execute the dbt project directly inside Snowflake Workspaces.
-- Replace <YOUR_WORKSPACE_NAME> with your actual Snowflake Workspace name.

USE ROLE DEVOPS;
USE WAREHOUSE COMPUTE_WH;
ALTER WAREHOUSE COMPUTE_WH RESUME IF SUSPENDED;

-- 1. Compile only (validates Jinja, YAML, and SQL without touching Snowflake objects)
EXECUTE DBT PROJECT FROM WORKSPACE USER$FBURNELLI.PUBLIC."<YOUR_WORKSPACE_NAME>"
  PROJECT_ROOT = 'dbt'
  ARGS = 'compile';

-- 2. Full build (runs models, enforces Data Contracts, and executes all data tests)
EXECUTE DBT PROJECT FROM WORKSPACE USER$FBURNELLI.PUBLIC."<YOUR_WORKSPACE_NAME>"
  PROJECT_ROOT = 'dbt'
  ARGS = 'build';

-- 3. FinOps safeguard: suspend the dbt-managed Dynamic Table after testing
ALTER DYNAMIC TABLE SIX_MARKET_DATA.ANALYTICS.FCT_ETF_LOOKTHROUGH_EXPOSURE SUSPEND;
