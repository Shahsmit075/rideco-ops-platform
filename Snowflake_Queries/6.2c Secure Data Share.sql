USE DATABASE RIDECO;
USE SCHEMA OPS;
USE WAREHOUSE RIDECO_WH;

-- Step 1: Create the share
CREATE SHARE rideco_city_share;

-- Step 2: Grant access to database and schema
GRANT USAGE ON DATABASE RIDECO TO SHARE rideco_city_share;
GRANT USAGE ON SCHEMA RIDECO.OPS TO SHARE rideco_city_share;

-- Step 3: Grant access to the specific table
GRANT SELECT ON TABLE RIDECO.OPS.CITY_REVENUE TO SHARE rideco_city_share;

-- Step 4: Add a consumer account
ALTER SHARE rideco_city_share ADD ACCOUNTS = YCVDWJY.EL80687;

-- Step 5: Verify the share
SHOW SHARES;
DESC SHARE rideco_city_share;



--------------
-- Step 1: Enable auto-fulfillment on the provider account (run once, requires ORGADMIN)
USE ROLE ORGADMIN;
SELECT SYSTEM$ENABLE_GLOBAL_DATA_SHARING_FOR_ACCOUNT('QE76139');

-- Step 2: Switch to ACCOUNTADMIN to manage the listing
USE ROLE ACCOUNTADMIN;

-- Step 3: Create or alter the listing to enable auto-fulfillment to your region
-- Option A: If using Snowsight UI
--   Go to Data Products > Provider Studio > Select listing > Edit > 
--   Under "Which regions?" select the target consumer regions (including yours)

-- Option B: If using SQL (ALTER LISTING)
ALTER LISTING <listing_name> SET
  AUTO_FULFILLMENT = 'CROSS_REGION';

-- Step 3a: Set replication schedule (optional, controls refresh frequency)
ALTER LISTING <listing_name> SET
  REPLICATION_SCHEDULE = '60 MINUTE';

-- Step 4: Add your consumer account (for private listings)
ALTER LISTING <listing_name> ADD CONSUMER ACCOUNT '<your_account_locator>';



SHOW LISTINGS;
SHOW SHARES;

USE ROLE ACCOUNTADMIN;

CREATE EXTERNAL LISTING RIDECO_CITY_LISTING
SHARE RIDECO_CITY_SHARE AS
$$
  title: "RideCo City Revenue Data"
  description: "Shared city revenue data from RideCo"
  listing_terms:
    type: "OFFLINE"
  targets:
    accounts: ["YCVDWJY.EL80687"]
  auto_fulfillment:
    refresh_type: SUB_DATABASE
    refresh_schedule: "60 MINUTE"
$$;

-- Check listing exists and is published
SHOW LISTINGS;
DESCRIBE LISTING RIDECO_CITY_LISTING;

-- Check share is intact
SHOW SHARES;
DESC SHARE RIDECO_CITY_SHARE;

-- Check auto-fulfillment status
SELECT SYSTEM$SHOW_LISTING_AUTO_FULFILLMENT_STATUS('RIDECO_CITY_LISTING');