-- ============================================================
-- BRFSS Reference Table: Variable Dictionary
-- Stores survey variable definitions and classifications
-- Partitioned by reference year to support future survey cycles
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_reference.ref_variable_dictionary (
    survey_year STRING,
    variable_number STRING,
    variable_name STRING,
    variable_label STRING,
    data_type STRING,
    format_name STRING,
    variable_classification STRING,
    indicator_group STRING,
    notes STRING
)

PARTITIONED BY (
    reference_year STRING
)

ROW FORMAT SERDE
    'org.apache.hadoop.hive.serde2.OpenCSVSerde'

STORED AS TEXTFILE

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/reference/ny-state/brfss/variable_dictionary/'

TBLPROPERTIES (
    'skip.header.line.count' = '1'
);
