-- ============================================================
-- BRFSS Reference Table: Value Mapping
-- Stores survey response codes, labels, classifications
-- and numeric response ranges
-- Partitioned by reference year to support future survey cycles
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_reference.ref_value_mapping (
    survey_year STRING,
    variable_name STRING,
    response_code STRING,
    response_label STRING,
    response_classification STRING,
    range_min STRING,
    range_max STRING,
    notes STRING
)

PARTITIONED BY (
    reference_year STRING
)

ROW FORMAT SERDE
    'org.apache.hadoop.hive.serde2.OpenCSVSerde'

STORED AS TEXTFILE

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/reference/ny-state/brfss/value_mapping/'

TBLPROPERTIES (
    'skip.header.line.count' = '1'
);
