-- ============================================================
-- BRFSS Reference Table: Indicator Definition
-- Stores indicator configurations, calculation methods,
-- eligibility criteria and survey design assignments
-- Partitioned by reference year to support future survey cycles
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_reference.ref_indicator_definition (
    survey_year STRING,
    indicator_id STRING,
    indicator_group STRING,
    indicator_title STRING,
    source_variable STRING,
    calculation_type STRING,
    category_rule STRING,
    custom_recode STRING,
    numerator_definition STRING,
    denominator_definition STRING,
    included_response_classifications STRING,
    eligibility_definition STRING,
    age_adjustment STRING,
    unit STRING,
    notes STRING,
    enabled STRING,
    state_survey_design_id STRING,
    county_survey_design_id STRING,
    state_assignment_status STRING,
    county_assignment_status STRING
)

PARTITIONED BY (
    reference_year STRING
)

ROW FORMAT SERDE
    'org.apache.hadoop.hive.serde2.OpenCSVSerde'

STORED AS TEXTFILE

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/reference/ny-state/brfss/indicator_definition/'

TBLPROPERTIES (
    'skip.header.line.count' = '1'
);
