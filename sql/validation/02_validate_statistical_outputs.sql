-- ============================================================
-- BRFSS Validation: Statistical Outputs
-- Validate indicator configurations, statistical output coverage,
-- consolidated record counts and duplicate estimates
-- Validation baseline: 2024 survey
-- ============================================================


-- ============================================================
-- SECTION 1: VALIDATE INDICATOR CONFIGURATION COVERAGE
-- Expected result: 162 unique indicators per geographic area
-- ============================================================

SELECT
    survey_year,
    geographic_level,
    geographic_area,
    COUNT(*) AS total_configurations,
    COUNT(DISTINCT indicator_id) AS unique_indicators
FROM brfss_db_curated.brfss_indicator_design
WHERE survey_year = 2024
GROUP BY
    survey_year,
    geographic_level,
    geographic_area
ORDER BY geographic_area;


-- ============================================================
-- SECTION 2: VALIDATE SURVEY DESIGN ASSIGNMENTS
-- ============================================================

SELECT
    geographic_area,
    survey_design_id,
    weight_column,
    COUNT(*) AS configuration_count
FROM brfss_db_curated.brfss_indicator_design
WHERE survey_year = 2024
GROUP BY
    geographic_area,
    survey_design_id,
    weight_column
ORDER BY geographic_area, survey_design_id;


-- ============================================================
-- SECTION 3: VALIDATE REQUIRED SURVEY DESIGN FIELDS
-- Expected result: 0 missing values in each required field
-- ============================================================

SELECT
    COUNT(*) AS total_configurations,
    COUNT_IF(geographic_area IS NULL) AS missing_geography,
    COUNT_IF(survey_design_id IS NULL) AS missing_design,
    COUNT_IF(weight_column IS NULL) AS missing_weight,
    COUNT_IF(psu_column IS NULL) AS missing_psu,
    COUNT_IF(strata_column IS NULL) AS missing_strata,
    COUNT_IF(confidence_level IS NULL) AS missing_confidence
FROM brfss_db_curated.brfss_indicator_design
WHERE survey_year = 2024;


-- ============================================================
-- SECTION 4: VALIDATE STATISTICAL ENGINE OUTPUTS
-- ============================================================

SELECT
    'Crude' AS statistical_engine,
    geographic_area,
    COUNT(*) AS total_records,
    COUNT(DISTINCT indicator_id) AS unique_indicators
FROM brfss_db_curated.brfss_crude_prevalence
WHERE survey_year = 2024
GROUP BY geographic_area

UNION ALL

SELECT
    'Age-adjusted',
    geographic_area,
    COUNT(*),
    COUNT(DISTINCT indicator_id)
FROM brfss_db_curated.brfss_age_adjusted_prevalence
WHERE survey_year = 2024
GROUP BY geographic_area

UNION ALL

SELECT
    'Demographic',
    geographic_area,
    COUNT(*),
    COUNT(DISTINCT indicator_id)
FROM brfss_db_curated.brfss_demographic_prevalence
WHERE survey_year = 2024
GROUP BY geographic_area

ORDER BY statistical_engine, geographic_area;


-- ============================================================
-- SECTION 5: VALIDATE CONSOLIDATED STATISTICAL RESULTS
-- ============================================================

SELECT
    survey_year,
    geographic_area,
    estimate_type,
    COUNT(*) AS total_records,
    COUNT(DISTINCT indicator_id) AS unique_indicators
FROM brfss_db_curated.brfss_statistical_results
WHERE survey_year = 2024
GROUP BY
    survey_year,
    geographic_area,
    estimate_type
ORDER BY geographic_area, estimate_type;


-- ============================================================
-- SECTION 6: RECONCILE ENGINE AND CONSOLIDATED RECORD COUNTS
-- Expected difference: 0
-- ============================================================

WITH engine_counts AS (

    SELECT COUNT(*) AS total_records
    FROM brfss_db_curated.brfss_crude_prevalence
    WHERE survey_year = 2024

    UNION ALL

    SELECT COUNT(*)
    FROM brfss_db_curated.brfss_age_adjusted_prevalence
    WHERE survey_year = 2024

    UNION ALL

    SELECT COUNT(*)
    FROM brfss_db_curated.brfss_demographic_prevalence
    WHERE survey_year = 2024
),

engine_total AS (

    SELECT SUM(total_records) AS engine_records
    FROM engine_counts
),

consolidated_total AS (

    SELECT COUNT(*) AS consolidated_records
    FROM brfss_db_curated.brfss_statistical_results
    WHERE survey_year = 2024
)

SELECT
    engine_records,
    consolidated_records,
    engine_records - consolidated_records AS record_difference
FROM engine_total
CROSS JOIN consolidated_total;


-- ============================================================
-- SECTION 7: VALIDATE DUPLICATE STATISTICAL ESTIMATES
-- Expected result: no records returned
-- ============================================================

SELECT
    survey_year,
    geographic_area,
    indicator_id,
    response_category,
    estimate_type,
    demographic_type,
    demographic_category,
    COUNT(*) AS duplicate_count
FROM brfss_db_curated.brfss_statistical_results
GROUP BY
    survey_year,
    geographic_area,
    indicator_id,
    response_category,
    estimate_type,
    demographic_type,
    demographic_category
HAVING COUNT(*) > 1;
