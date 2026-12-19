# Validation summary — 2024 survey

## Baseline and geographic expansion

| Measure | New York State | Orange County | Ulster County |
|---|---:|---:|---:|
| Survey respondent records | 43,913 | 707 | 444 |
| Enabled indicator configurations | 162 | 162 | 162 |
| Crude estimate records | 860 | 645 | 592 |
| Age-adjusted estimate records | 860 | 645 | 592 |
| Demographic estimate records | 31,192 | 15,951 | 13,974 |
| Consolidated records | 32,912 | 17,241 | 15,158 |

The first two geographies contributed 50,153 records; the automated Ulster test added 15,158 for a combined 65,311. The previously processed geography record counts and reporting classifications were unchanged.

## Reliability distribution

| Geography | Reportable | Caution | Suppress | Review | Total |
|---|---:|---:|---:|---:|---:|
| New York State | 18,894 | 6,180 | 7,838 | 0 | 32,912 |
| Orange County | 3,467 | 2,420 | 11,354 | 0 | 17,241 |
| Ulster County | 2,156 | 2,042 | 10,960 | 0 | 15,158 |
| **Total** | **24,517** | **10,642** | **30,152** | **0** | **65,311** |

The unit is an estimate record, not a person. The results demonstrate how reporting eligibility varies with geographic and demographic granularity.

## Tests performed

| Test | Observed outcome |
|---|---|
| Request with existing results | Rejected by duplicate-prevention gate |
| Invalid geographic area | Rejected by geography check |
| Automated new county | Ulster processing succeeded after correction and redrive |
| Indicator configuration completeness | 162 per geography |
| Output existence and consolidated counts | All three output tables present; counts reconcile |
| Previously processed geography counts and reporting actions | Preserved |
| Duplicate consolidated estimate key | 0 records returned |
| Ulster suppression-rule mismatch | 0 |
| Ulster caution-rule mismatch | 0 |
| Ulster reportable-rule mismatch | 0 |
| Ulster calculation-bound check with tolerance | 0 |
| SPICE refresh | Completed |
| Dashboard geographic control test | County selection and dynamic pie titles verified |

The initial calculation-bound check identified three prevalence values of 100.00000000000003, arising from floating-point precision. All three had denominators below 50 and were classified as Suppress. The validation query was corrected to allow a tolerance of 0.000001 percentage points; stored data and statistical methods were not changed.

## Reusable Athena checks

Example duplicate check across all waves:

```sql
SELECT survey_year, geographic_area, indicator_id,
       response_category, estimate_type, demographic_type,
       demographic_category, COUNT(*) AS duplicate_count
FROM brfss_db_curated.brfss_statistical_results
GROUP BY survey_year, geographic_area, indicator_id,
         response_category, estimate_type, demographic_type,
         demographic_category
HAVING COUNT(*) > 1;
```

Example reliability and bounds check for the validated test geography:

```sql
SELECT COUNT(*) AS calculation_errors
FROM brfss_db_curated.brfss_statistical_results
WHERE survey_year = 2024
  AND geographic_area = 'Ulster County'
  AND (
      unweighted_numerator > unweighted_denominator
      OR unweighted_numerator < 0
      OR unweighted_denominator <= 0
      OR prevalence < -0.000001
      OR prevalence > 100.000001
      OR standard_error < 0
      OR ci_lower > ci_upper
      OR prevalence < ci_lower - 0.000001
      OR prevalence > ci_upper + 0.000001
  );
```

This bounds check intentionally allows normal-approximation confidence intervals beyond the prevalence range. It does not detect all missing/nonfinite values or independently validate survey weights, routing, variance or representativeness. Separate classification tests were performed for suppression, caution and reportable rules.

## Recovery test: sparse response factor

The first Ulster execution failed at BRFSS081 because only one eligible response category was observed. The engine was changed to retain eligible reference-defined factor levels and not drop them when subsetting demographics. It now retains observed output categories after computing estimates.

The subsequent redrive completed the R execution and downstream workflow. The one-response result remained in the internal data with Suppress status. It is not meaningful as an externally reportable population estimate.

## Unresolved items

The successful run reported 34 R warnings without the individual warning messages. The tests did not establish numerical equivalence for all estimates, and future survey-year execution has not been tested. These limitations must remain visible in any portfolio description.
