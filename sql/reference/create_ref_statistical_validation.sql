-- ============================================================
-- BRFSS Reference Table: Statistical Validation
-- Stores statistical reliability thresholds, validation rules,
-- reporting actions and methodological references
-- Shared reference table across survey cycles
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_reference.ref_statistical_validation (
    rule_id STRING,
    rule_group STRING,
    metric STRING,
    operator STRING,
    threshold STRING,
    unit STRING,
    action STRING,
    priority STRING,
    source STRING,
    message STRING
)

ROW FORMAT SERDE
    'org.apache.hadoop.hive.serde2.OpenCSVSerde'

STORED AS TEXTFILE

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/reference/ny-state/brfss/statistical_validation/'

TBLPROPERTIES (
    'skip.header.line.count' = '1'
);
