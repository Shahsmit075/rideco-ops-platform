
USE DATABASE RIDECO;
USE SCHEMA OPS;
USE WAREHOUSE RIDECO_WH;

-- Masking policy for first_name and last_name
CREATE OR REPLACE MASKING POLICY mask_name
    AS (val STRING) RETURNS STRING ->
    CASE
        WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN', 'SYSADMIN') THEN val
        ELSE '***MASKED***'
    END;

-- Masking policy for license_plate
CREATE OR REPLACE MASKING POLICY mask_license_plate
    AS (val STRING) RETURNS STRING ->
    CASE
        WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN', 'SYSADMIN') THEN val
        ELSE CONCAT(LEFT(val, 2), '****')
    END;

-- Apply to DRIVERS table
ALTER TABLE DRIVERS MODIFY COLUMN first_name
    SET MASKING POLICY mask_name;

ALTER TABLE DRIVERS MODIFY COLUMN last_name
    SET MASKING POLICY mask_name;

ALTER TABLE DRIVERS MODIFY COLUMN license_plate
    SET MASKING POLICY mask_license_plate;


SELECT DISTINCT first_name from DRIVERS;


-----------------------