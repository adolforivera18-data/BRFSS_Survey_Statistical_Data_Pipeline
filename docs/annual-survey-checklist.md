# New survey-cycle preparation

This checklist preserves the deliberate separation between survey-specific manual preparation and repeatable statistical automation. The 2024 implementation was tested; future survey years have not yet been processed.

## 1. Prepare the new delivery

- [ ] Obtain the authorized unformatted respondent file and accompanying questionnaire, dictionary, variable distribution, weighting and reporting documentation.
- [ ] Compare the new schema and question routing against the prior survey.
- [ ] Confirm county identifiers, geographic labels, weight fields, PSU, strata, questionnaire split/version variables and coding conventions.
- [ ] Validate and revise the four survey-specific reference files: variable dictionary, value mapping, indicator definition and survey design.
- [ ] Preserve stable indicator IDs only where definitions remain comparable; document changes in eligibility or question wording. Do not infer longitudinal comparability from a repeated ID alone.
- [ ] Confirm the standard population reference remains appropriate; version a changed standard rather than silently replacing it.

## 2. Ingest and register source data

- [ ] Upload the new raw survey files to their annual S3 location.
- [ ] Upload each reference CSV to its own `reference_year=<year>/` folder. Retain the physical `survey_year` CSV column.
- [ ] Create the new survey-specific raw Athena table, using the actual schema for that year.
- [ ] Repair the shared partitioned reference tables; repair/register raw partitions if the raw table is partitioned. For a year-specific unpartitioned raw table, ensure its LOCATION points directly to the intended year's files.
- [ ] Validate row counts, types, coverage and correspondence between `reference_year` and `survey_year`.

## 3. Recode and validate

- [ ] Adapt the year-specific recoding SQL to the new questionnaire and raw schema.
- [ ] Create `brfss_survey_recoded_<year>` pointing only to that year's curated respondent data.
- [ ] Reconcile raw and recoded record counts, county counts, age groups, selected response frequencies, missingness and weights.
- [ ] Confirm that the recoded data provides the standardized variable names expected by the R engine and indicator references.

## 4. Prepare statistical output partitions

The R engine writes the Parquet files later. During manual preparation, register the three annual output locations in the existing shared Athena tables before Step Functions validates them. Register explicit locations even if the S3 files do not yet exist.

Example for 2027 (replace `<DATA_LAKE_BUCKET>` with the authorized bucket name):

```sql
ALTER TABLE brfss_db_curated.brfss_crude_prevalence
ADD IF NOT EXISTS PARTITION (survey_year = 2027)
LOCATION 's3://<DATA_LAKE_BUCKET>/curated/ny-state/brfss/crude_prevalence/survey_year=2027/';

ALTER TABLE brfss_db_curated.brfss_age_adjusted_prevalence
ADD IF NOT EXISTS PARTITION (survey_year = 2027)
LOCATION 's3://<DATA_LAKE_BUCKET>/curated/ny-state/brfss/age_adjusted_prevalence/survey_year=2027/';

ALTER TABLE brfss_db_curated.brfss_demographic_prevalence
ADD IF NOT EXISTS PARTITION (survey_year = 2027)
LOCATION 's3://<DATA_LAKE_BUCKET>/curated/ny-state/brfss/demographic_prevalence/survey_year=2027/';
```

- [ ] Verify the three registered partition locations.
- [ ] Verify that the shared indicator-design and consolidated tables retain their year-partitioned schema and that the automation role can insert into new year partitions.
- [ ] Confirm that existing years remain untouched.

This is an explicit manual preparation step, not an interruption in the automated workflow. The statistical result tables use Glue catalog partitions, not partition projection. No new orchestration states are required for this selected approach.

## 5. Start automated processing

- [ ] Confirm the correct deployed image, task definition revision, state-machine definition and IAM permissions.
- [ ] Start with a single previously unprocessed geography and the new survey year. Do not use a MAX-year query.
- [ ] Monitor CloudWatch, check all output tables and review warnings and statistical reliability.
- [ ] Reconcile output counts and validate the new wave's substantive indicator calculations against source methodology.
- [ ] Confirm the QuickSight SPICE refresh succeeds; update the county and survey-year controls as necessary.
- [ ] Verify existing years are still available and that cross-year comparisons are legitimate for the selected indicators.

Do not assume that a structurally valid new wave is analytically equivalent to a prior one. Repeated survey cycles require documented statistical review.
