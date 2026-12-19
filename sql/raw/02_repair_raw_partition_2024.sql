-- ============================================================
-- BRFSS Raw Survey Partition Registration
-- Register the 2024 survey partition
-- Execute after raw table creation
-- ============================================================

ALTER TABLE brfss_db_raw.raw_brfss_opencsv_2024
ADD IF NOT EXISTS PARTITION (survey_year = 2024)
LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/raw/ny-state/brfss/survey_year=2024/';
