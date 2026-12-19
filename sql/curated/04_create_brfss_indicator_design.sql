-- ============================================================
-- BRFSS Curated Table: Indicator Design
-- Stores indicator configurations and assigned survey designs
-- for each survey year and geographic area
-- Populated by AWS Step Functions before statistical processing
-- ============================================================

CREATE EXTERNAL TABLE IF NOT EXISTS brfss_db_curated.brfss_indicator_design (
    indicator_id STRING,
    indicator_group STRING,
    indicator_title STRING,
    source_variable STRING,
    response_column STRING,
    calculation_type STRING,
    category_rule STRING,
    numerator_definition STRING,
    denominator_definition STRING,
    included_response_classifications STRING,
    eligibility_definition STRING,
    age_adjustment STRING,
    unit STRING,
    geographic_level VARCHAR(6),
    survey_design_id STRING,
    assignment_status STRING,
    population_type STRING,
    original_weight_variable STRING,
    weight_column VARCHAR(16),
    psu_column VARCHAR(10),
    strata_column VARCHAR(13),
    version_column VARCHAR(21),
    eligible_versions STRING,
    nest BOOLEAN,
    lonely_psu STRING,
    confidence_level DOUBLE,
    variance_method STRING,
    design_validation_status STRING,
    positive_eligible_records INT,
    orange_positive_eligible_records INT,
    geographic_area STRING
)

PARTITIONED BY (
    survey_year INT
)

STORED AS PARQUET

LOCATION
    's3://publichealth-project-data-lake-152125350281-us-east-2-an/curated/ny-state/brfss/indicator_design/'

TBLPROPERTIES (
    'parquet.compression' = 'GZIP'
);
