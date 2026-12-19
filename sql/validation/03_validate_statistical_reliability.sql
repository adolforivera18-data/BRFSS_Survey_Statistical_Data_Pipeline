-- ============================================================
-- BRFSS Validation: Statistical Reliability
-- Validate reporting actions, relative standard errors,
-- confidence interval half-widths and calculation bounds
-- Validation baseline: 2024 survey
-- ============================================================


-- ============================================================
-- SECTION 1: VALIDATE REPORTING ACTION DISTRIBUTION
-- ============================================================

SELECT
    survey_year,
    geographic_area,
    reporting_action,
    COUNT(*) AS total_records
FROM brfss_db_curated.brfss_statistical_results
WHERE survey_year = 2024
GROUP BY
    survey_year,
    geographic_area,
    reporting_action
ORDER BY geographic_area, reporting_action;


-- ============================================================
-- SECTION 2: VALIDATE REPORTING ACTION ASSIGNMENTS
-- Recalculate expected reporting actions using the same
-- thresholds and priority order as the production pipeline
-- Expected result: 0 errors in each classification
-- ============================================================

WITH expected_actions AS (

    SELECT
        *,
        CASE
            WHEN unweighted_numerator < 6
                OR unweighted_denominator < 50
                THEN 'Suppress'

            WHEN prevalence IS NULL
                OR standard_error IS NULL
                OR ci_half_width IS NULL
                OR relative_standard_error IS NULL
                THEN 'Review'

            WHEN ci_half_width > 10
                OR relative_standard_error > 30
                THEN 'Caution'

            ELSE 'Reportable'

        END AS expected_reporting_action

    FROM brfss_db_curated.brfss_statistical_results
    WHERE survey_year = 2024
)

SELECT
    geographic_area,

    COUNT_IF(
        expected_reporting_action = 'Suppress'
        AND reporting_action IS DISTINCT FROM expected_reporting_action
    ) AS suppression_errors,

    COUNT_IF(
        expected_reporting_action = 'Caution'
        AND reporting_action IS DISTINCT FROM expected_reporting_action
    ) AS caution_errors,

    COUNT_IF(
        expected_reporting_action = 'Reportable'
        AND reporting_action IS DISTINCT FROM expected_reporting_action
    ) AS reportable_errors,

    COUNT_IF(
        expected_reporting_action = 'Review'
        AND reporting_action IS DISTINCT FROM expected_reporting_action
    ) AS review_errors

FROM expected_actions
GROUP BY geographic_area
ORDER BY geographic_area;


-- ============================================================
-- SECTION 3: VALIDATE STATISTICAL RELIABILITY CALCULATIONS
-- Apply floating-point tolerance of 0.000001
-- Expected result: 0 calculation errors
-- ============================================================

SELECT
    geographic_area,

    COUNT_IF(
        ABS(
            relative_standard_error -
            (100.0 * standard_error / NULLIF(prevalence, 0))
        ) > 0.000001

        OR (
            (relative_standard_error IS NULL) <>
            ((100.0 * standard_error / NULLIF(prevalence, 0)) IS NULL)
        )
    ) AS rse_calculation_errors,

    COUNT_IF(
        ABS(
            ci_half_width - ((ci_upper - ci_lower) / 2.0)
        ) > 0.000001

        OR (
            (ci_half_width IS NULL) <>
            (((ci_upper - ci_lower) / 2.0) IS NULL)
        )
    ) AS ci_half_width_calculation_errors

FROM brfss_db_curated.brfss_statistical_results
WHERE survey_year = 2024
GROUP BY geographic_area
ORDER BY geographic_area;


-- ============================================================
-- SECTION 4: VALIDATE STATISTICAL CALCULATION BOUNDS
-- Allow minor floating-point differences
-- Confidence limits may extend beyond 0% and 100%
-- under normal-approximation variance estimation
-- ============================================================

SELECT
    geographic_area,
    COUNT_IF(
        unweighted_numerator > unweighted_denominator
        OR unweighted_numerator < 0
        OR unweighted_denominator <= 0
        OR prevalence < -0.000001
        OR prevalence > 100.000001
        OR standard_error < 0
        OR ci_lower > ci_upper
        OR prevalence < ci_lower - 0.000001
        OR prevalence > ci_upper + 0.000001
    ) AS calculation_errors

FROM brfss_db_curated.brfss_statistical_results
WHERE survey_year = 2024
GROUP BY geographic_area
ORDER BY geographic_area;


-- ============================================================
-- SECTION 5: SUMMARIZE STATISTICAL RELIABILITY
-- Percentage of estimate records by reporting classification
-- ============================================================

SELECT
    survey_year,
    geographic_area,
    reporting_action,
    COUNT(*) AS total_records,

    ROUND(
        100.0 * COUNT(*) /
        SUM(COUNT(*)) OVER (
            PARTITION BY survey_year, geographic_area
        ),
        2
    ) AS percentage_of_estimates

FROM brfss_db_curated.brfss_statistical_results
WHERE survey_year = 2024
GROUP BY
    survey_year,
    geographic_area,
    reporting_action
ORDER BY geographic_area, reporting_action;
