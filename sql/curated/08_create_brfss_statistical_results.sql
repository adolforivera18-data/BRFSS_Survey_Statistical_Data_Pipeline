-- ============================================================
-- BRFSS Curated Table: Statistical Results
-- Consolidates crude, age-adjusted and demographic prevalence
-- estimates with statistical reliability metrics and reporting actions
-- Populated through AWS Step Functions orchestration
-- Serves as the final QuickSight reporting dataset
-- Partitioned by survey year
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_curated.brfss_statistical_results (
    geographic_level STRING,
    geographic_area STRING,
    indicator_id STRING,
    indicator_group STRING,
    indicator_title STRING,
    source_variable STRING,
    response_category STRING,
    estimate_type STRING,
    demographic_type STRING,
    demographic_category STRING,
    unweighted_numerator INT,
    unweighted_denominator INT,
    prevalence DOUBLE,
    standard_error DOUBLE,
    ci_lower DOUBLE,
    ci_upper DOUBLE,
    survey_design_id STRING,
    assignment_status STRING,
    relative_standard_error DOUBLE,
    ci_half_width DOUBLE,
    reporting_action VARCHAR(10),
    reporting_note STRING
)

PARTITIONED BY (
    survey_year INT
)

STORED AS PARQUET

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/curated/ny-state/brfss/statistical_results/'

TBLPROPERTIES (
    'parquet.compression' = 'GZIP'
);
