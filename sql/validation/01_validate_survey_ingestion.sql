-- ============================================================
-- BRFSS Validation: Survey Ingestion
-- Validate reference data, respondent counts, recoded schema,
-- geographic coverage and selected response distributions
-- Validation baseline: 2024 survey
-- ============================================================


-- ============================================================
-- SECTION 1: VALIDATE REFERENCE TABLE RECORD COUNTS
-- ============================================================

SELECT 'Variable Dictionary' AS reference_table,
       COUNT(*) AS record_count
FROM brfss_db_reference.ref_variable_dictionary
WHERE reference_year = '2024'

UNION ALL

SELECT 'Value Mapping', COUNT(*)
FROM brfss_db_reference.ref_value_mapping
WHERE reference_year = '2024'

UNION ALL

SELECT 'Indicator Definition', COUNT(*)
FROM brfss_db_reference.ref_indicator_definition
WHERE reference_year = '2024'

UNION ALL

SELECT 'Survey Design', COUNT(*)
FROM brfss_db_reference.ref_survey_design
WHERE reference_year = '2024';


-- ============================================================
-- SECTION 2: VALIDATE REFERENCE YEAR CONSISTENCY
-- Expected result: 0 mismatched records for each table
-- ============================================================

SELECT 'Variable Dictionary' AS reference_table,
       COUNT(*) AS mismatched_records
FROM brfss_db_reference.ref_variable_dictionary
WHERE survey_year IS DISTINCT FROM reference_year

UNION ALL

SELECT 'Value Mapping', COUNT(*)
FROM brfss_db_reference.ref_value_mapping
WHERE survey_year IS DISTINCT FROM reference_year

UNION ALL

SELECT 'Indicator Definition', COUNT(*)
FROM brfss_db_reference.ref_indicator_definition
WHERE survey_year IS DISTINCT FROM reference_year

UNION ALL

SELECT 'Survey Design', COUNT(*)
FROM brfss_db_reference.ref_survey_design
WHERE survey_year IS DISTINCT FROM reference_year;


-- ============================================================
-- SECTION 3: RECONCILE RAW AND RECODED RESPONDENT COUNTS
-- Expected result: 43,913 records in each table
-- ============================================================

SELECT 'Raw Survey Table' AS table_name,
       COUNT(*) AS total_records
FROM brfss_db_raw.raw_brfss_opencsv_2024
WHERE survey_year = 2024

UNION ALL

SELECT 'Recoded Survey Table', COUNT(*)
FROM brfss_db_curated.brfss_survey_recoded_2024
WHERE survey_year = 2024;


-- ============================================================
-- SECTION 4: VALIDATE TABLE SCHEMAS
-- Expected raw columns: 354
-- Expected recoded columns: 357
-- ============================================================

SELECT table_name,
       COUNT(*) AS column_count
FROM information_schema.columns
WHERE
    (table_schema = 'brfss_db_raw'
        AND table_name = 'raw_brfss_opencsv_2024')
    OR
    (table_schema = 'brfss_db_curated'
        AND table_name = 'brfss_survey_recoded_2024')
GROUP BY table_name;


-- ============================================================
-- SECTION 5: VALIDATE GEOGRAPHIC COVERAGE
-- ============================================================

SELECT
    survey_year,
    county_code,
    county_name,
    county_response_classification,
    COUNT(*) AS respondent_count
FROM brfss_db_curated.brfss_survey_recoded_2024
WHERE survey_year = 2024
GROUP BY
    survey_year,
    county_code,
    county_name,
    county_response_classification
ORDER BY respondent_count DESC;


-- ============================================================
-- SECTION 6: VALIDATE AGE GROUP CLASSIFICATIONS
-- ============================================================

SELECT
    age_group,
    COUNT(*) AS statewide_records,
    COUNT_IF(county_name = 'Orange County')
        AS orange_county_records,
    COUNT_IF(county_name = 'Ulster County')
        AS ulster_county_records
FROM brfss_db_curated.brfss_survey_recoded_2024
WHERE survey_year = 2024
GROUP BY age_group, age_group_order
ORDER BY age_group_order;


-- ============================================================
-- SECTION 7: VALIDATE SELECTED INDICATOR RESPONSE DISTRIBUTION
-- Example: Mentally unhealthy days in past 30 days
-- ============================================================

SELECT
    menthlth_label,
    COUNT(*) AS statewide_records,
    COUNT_IF(county_name = 'Orange County')
        AS orange_county_records,
    COUNT_IF(county_name = 'Ulster County')
        AS ulster_county_records
FROM brfss_db_curated.brfss_survey_recoded_2024
WHERE survey_year = 2024
GROUP BY menthlth_label
ORDER BY statewide_records DESC;


-- ============================================================
-- SECTION 8: VALIDATE COUNTY WEIGHT COVERAGE
-- ============================================================

SELECT
    county_name,
    COUNT(*) AS total_respondents,
    COUNT_IF(county_weight > 0) AS valid_county_weights,
    COUNT_IF(county_weight IS NULL OR county_weight <= 0)
        AS invalid_county_weights
FROM brfss_db_curated.brfss_survey_recoded_2024
WHERE survey_year = 2024
GROUP BY county_name
ORDER BY total_respondents DESC;
