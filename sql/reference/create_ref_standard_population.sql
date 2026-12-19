-- ============================================================
-- BRFSS Reference Table: Standard Population
-- Stores the 2000 U.S. standard adult population proportions
-- used for direct age standardization
-- Shared reference table across survey cycles
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_reference.ref_standard_population (
    standard_population_id STRING,
    standard_population_year STRING,
    age_group_order STRING,
    age_group STRING,
    age_min STRING,
    age_max STRING,
    standard_proportion STRING,
    source STRING
)

ROW FORMAT SERDE
    'org.apache.hadoop.hive.serde2.OpenCSVSerde'

STORED AS TEXTFILE

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/reference/ny-state/brfss/standard_population/'

TBLPROPERTIES (
    'skip.header.line.count' = '1'
);
