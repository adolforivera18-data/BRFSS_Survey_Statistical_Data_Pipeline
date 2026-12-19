# BRFSS Data and Statistical Validation

This directory contains SQL validation queries used to assess data integrity,
survey design completeness, statistical outputs and reporting reliability
for the 2024 BRFSS pipeline.

## Validation Scripts

| Script | Purpose |
|---|---|
| 01_validate_survey_ingestion.sql | Reference integrity, respondent counts, schema and demographic recoding |
| 02_validate_statistical_outputs.sql | Survey design assignments, output completeness, record reconciliation and duplicate detection |
| 03_validate_statistical_reliability.sql | Reporting classifications, reliability metrics and calculation bounds |

## Survey Ingestion Results

| Validation Metric | Result |
|---|---:|
| Variable dictionary records | 353 |
| Value mapping records | 1,403 |
| Indicator definitions | 173 |
| Enabled indicators | 162 |
| Survey designs | 14 |
| Reference-year mismatches | 0 |
| Raw respondent records | 43,913 |
| Recoded respondent records | 43,913 |
| Raw table columns | 354 |
| Recoded table columns | 357 |
| Valid counties | 62 |
| Orange County respondents | 707 |
| Ulster County respondents | 444 |

## Statistical Output Results

| Statistical Output | New York State | Orange County | Ulster County | Total |
|---|---:|---:|---:|---:|
| Indicator configurations | 162 | 162 | 162 | 486 |
| Crude prevalence | 860 | 645 | 592 | 2,097 |
| Age-adjusted prevalence | 860 | 645 | 592 | 2,097 |
| Demographic prevalence | 31,192 | 15,951 | 13,974 | 61,117 |
| **Consolidated estimates** | **32,912** | **17,241** | **15,158** | **65,311** |

All three statistical output datasets reconciled with the consolidated
reporting table. No duplicate consolidated estimate keys were identified.

## Statistical Reliability Results

| Reporting Action | New York State | Orange County | Ulster County | Total |
|---|---:|---:|---:|---:|
| Reportable | 18,894 | 3,467 | 2,156 | 24,517 |
| Caution | 6,180 | 2,420 | 2,042 | 10,642 |
| Suppress | 7,838 | 11,354 | 10,960 | 30,152 |
| Review | 0 | 0 | 0 | 0 |
| **Total** | **32,912** | **17,241** | **15,158** | **65,311** |

### Reliability Thresholds

- **Suppress:** Unweighted numerator below 6 or denominator below 50.
- **Caution:** Relative standard error above 30% or confidence interval
  half-width above 10 percentage points, unless suppression applies.
- **Review:** Required statistical metrics are undefined, unless
  suppression applies.
- **Reportable:** Meets the configured statistical reliability thresholds.

## Automated Pipeline Validation

| Validation Test | Result |
|---|---|
| Duplicate processing request | Rejected |
| Invalid geographic area | Rejected |
| Ulster County automated processing | Passed |
| Statistical output reconciliation | Passed |
| Consolidated duplicate detection | Passed |
| Ulster County reporting classification checks | 0 errors |
| Ulster County calculation-bound checks | 0 errors |
| Preservation of existing geographic results | Passed |
| QuickSight SPICE refresh | Passed |

Calculation-bound validation incorporates a floating-point tolerance of
0.000001 to accommodate computational precision differences.

## Scope and Limitations

These results represent the validated 2024 survey pipeline. The SQL scripts
consolidate and extend the original validation queries for reuse.

Validation confirms structural integrity, output completeness and consistency
with configured reporting rules. It does not establish independent numerical
equivalence to official BRFSS estimates or guarantee population
representativeness. Future survey cycles require separate validation.

## Additional Documentation

- [Detailed Validation Summary](../../docs/validation-summary.md)
- [Statistical Methodology](../../docs/statistical-methodology.md)
- [Annual Survey Checklist](../../docs/annual-survey-checklist.md)
