-- ============================================================
-- BRFSS Reference Table: Survey Design
-- Stores survey weights, primary sampling units, strata,
-- questionnaire eligibility and variance estimation methods
-- Partitioned by reference year to support future survey cycles
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_reference.ref_survey_design (
    survey_year STRING,
    survey_design_id STRING,
    geographic_level STRING,
    population_type STRING,
    weight_variable STRING,
    psu_variable STRING,
    strata_variable STRING,
    version_variable STRING,
    eligible_versions STRING,
    nest STRING,
    lonely_psu STRING,
    confidence_level STRING,
    variance_method STRING,
    validation_status STRING,
    positive_eligible_records STRING,
    orange_positive_eligible_records STRING,
    notes STRING
)

PARTITIONED BY (
    reference_year STRING
)

ROW FORMAT SERDE
    'org.apache.hadoop.hive.serde2.OpenCSVSerde'

STORED AS TEXTFILE

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/reference/ny-state/brfss/survey_design/'

TBLPROPERTIES (
    'skip.header.line.count' = '1'
);
