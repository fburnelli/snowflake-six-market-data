-- 00_setup_db_and_grants.sql
-- One-off environment setup: least-privilege delegation and database/schema creation.

-- 1. Delegate read access on the Marketplace share from ACCOUNTADMIN to DEVOPS (run once)
USE ROLE ACCOUNTADMIN;
GRANT IMPORTED PRIVILEGES ON DATABASE SANCTIONED_SECURITIES_MONITORING TO ROLE DEVOPS;

-- Optional: enable auto-resume on COMPUTE_WH so Dynamic Tables can wake it automatically
-- ALTER WAREHOUSE COMPUTE_WH SET AUTO_RESUME = TRUE;

-- 2. Create target database and schemas using the working role DEVOPS
USE ROLE DEVOPS;
USE WAREHOUSE COMPUTE_WH;
ALTER WAREHOUSE COMPUTE_WH RESUME IF SUSPENDED;

CREATE DATABASE IF NOT EXISTS SIX_MARKET_DATA;
CREATE SCHEMA IF NOT EXISTS SIX_MARKET_DATA.RAW;
CREATE SCHEMA IF NOT EXISTS SIX_MARKET_DATA.ANALYTICS;
