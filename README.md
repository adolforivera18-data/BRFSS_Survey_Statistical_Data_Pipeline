# BRFSS Survey Statistical Data Pipeline

An AWS-based public health analytics pipeline that transforms Behavioral Risk Factor Surveillance System (BRFSS) survey data into weighted prevalence estimates, statistical reliability classifications and an interactive internal dashboard.

The project combines public health biostatistics with data engineering, containerized R processing, serverless orchestration and business intelligence. It was designed to support the New York State survey and county-level analyses on demand, without reprocessing previously completed geographies or survey cycles.

## About BRFSS

The [Behavioral Risk Factor Surveillance System (BRFSS)](https://www.cdc.gov/brfss/index.html) is the largest ongoing health-related telephone survey in the United States. Coordinated by the Centers for Disease Control and Prevention (CDC) in partnership with state and territorial health departments, it collects information about adult health conditions, behaviors and preventive services nationwide.

The survey covers chronic disease, mental health, substance use, preventive screenings, healthcare access and social and demographic characteristics. Its findings support public health surveillance, community health assessments, program planning and resource allocation.

BRFSS uses a complex survey sampling design involving survey weights, strata and primary sampling units (PSUs). Reliable analysis requires methods that account for these design features, as well as indicator-specific eligibility and questionnaire variation. At the county level, small samples and demographic breakdowns create additional challenges for statistical reliability.

While the national BRFSS program operates annually, this project processes the 2024 New York State county-level survey delivery and is designed to accommodate future survey cycles. The pipeline connects survey methodology to public health reporting through a reusable cloud-based statistical processing architecture.

## Project results

The 2024 dataset contains 43,913 statewide respondent records. The preparation process recodes the entire survey, including all 62 counties; statistical processing is requested only for selected geographic areas. At the time of validation, 162 enabled indicators had been processed for each of three geographies.

| Statistical outputs | New York State | Orange County | Ulster County | Total |
|---|---:|---:|---:|---:|
| Crude prevalence | 860 | 645 | 592 | 2,097 |
| Age-adjusted prevalence | 860 | 645 | 592 | 2,097 |
| Demographic prevalence | 31,192 | 15,951 | 13,974 | 61,117 |
| **Total estimate records** | **32,912** | **17,241** | **15,158** | **65,311** |

County respondent counts: Orange 707; Ulster 444. These are survey sample counts, not population counts. Estimate records are response categories and demographic breakdowns, not unique respondents or independent measurements.

The automated Ulster County execution completed successfully following a targeted R correction and Step Functions redrive. Its R pipeline took approximately 2.34 minutes; the successful orchestration stages took approximately 10 minutes 15 seconds in total, excluding troubleshooting and rebuild time. These are observed timings, not guarantees for other geographies.

## Pipeline Architecture

![BRFSS AWS pipeline overview](docs/architecture/brfss_pipeline_overview.svg)

The main vertical workflow shows survey preparation, on-demand statistical processing and dashboard delivery. The separate container build branch supplies the R execution environment when code changes. AWS IAM and CloudWatch support permissions and monitoring throughout.

For the detailed data flow, see the [end-to-end AWS architecture diagram](docs/architecture/brfss_architecture.svg) and the [architecture and orchestration documentation](docs/architecture/README.md).

### Technology stack

| Technology | Responsibility |
|---|---|
| Amazon S3 | Raw CSVs, reference files, recoded Parquet and curated statistical datasets |
| AWS Glue Data Catalog | Athena table metadata and partition registration |
| Amazon Athena / SQL | Survey-specific recoding, indicator-design assembly, validation and consolidation |
| R: survey, srvyr, dplyr, DBI, noctua, arrow | Complex survey processing, weighted estimates and Parquet export |
| Docker | Reproducible R execution environment |
| AWS CodeBuild and Amazon ECR | Build and store the statistical engine container |
| Amazon ECS with AWS Fargate | On-demand execution of the container |
| AWS Step Functions | Parameterized orchestration, validation gates, task coordination and dashboard refresh |
| Amazon CloudWatch | Runtime logs and failure investigation |
| AWS IAM | Service and task permissions |
| Amazon QuickSight / SPICE | Internal analytics dashboard |

Container build and statistical execution are separate workflows. The image is rebuilt when code changes, while processing occurs only when a geography/year is requested.

![Container build and execution architecture](docs/architecture/brfss_container_workflow.svg)

## Workflow

1. **Manual survey-cycle preparation:** upload raw data and reference metadata, register partitions, create the survey-specific raw and recoded tables, and validate the incoming data. Register the annual statistical output partitions before automation starts.
2. **Automated processing:** validate the requested year and geography and reject existing results; generate indicator configurations from reference tables; execute the R container; write geography-specific Parquet files under the requested survey year.
3. **Reporting:** validate the presence of all three statistical outputs, append standardized estimates to the consolidated table, calculate reliability metrics, and refresh the QuickSight SPICE dataset.

Example state-machine input (use only an unprocessed geography/year in a prepared survey cycle):

```json
{
  "survey_year": 2024,
  "geographic_area": "Ulster County"
}
```

This is the historical successful test input. Repeating it against the same completed deployment is expected to be rejected by the duplicate-prevention gate.

[View the successful AWS Step Functions execution graph](docs/architecture/step_functions_console.png).

## Statistical methodology and reliability

The statistical engine uses the assigned survey weights, strata and primary sampling units. Indicator definitions determine denominator eligibility and questionnaire version. Weighted crude estimates, directly age-adjusted estimates and crude demographic stratifications are produced with standard errors, confidence intervals and unweighted counts.

Reporting classifications are applied in Athena. These are the configured reporting rules for this project, not a guarantee of representativeness or a substitute for review of the underlying survey documentation.

| Classification | New York State | Orange County | Ulster County |
|---|---:|---:|---:|
| Reportable | 18,894 | 3,467 | 2,156 |
| Caution | 6,180 | 2,420 | 2,042 |
| Suppress | 7,838 | 11,354 | 10,960 |
| Review | 0 | 0 | 0 |

The county-level suppression rates demonstrate that smaller samples and finer demographic breakdowns can sharply reduce the number of estimates meeting the reporting thresholds. This does not by itself establish sampling bias or the validity of a particular estimate.

The original statewide versus Orange County reliability visualization is retained below (before Ulster was added). The table above includes the later Ulster test.

![Original 2024 statewide and Orange County reliability comparison](docs/figures/brfss_statistical_reliability.svg)

See [Statistical methodology](docs/statistical-methodology.md) for procedures, reporting rules and limitations.

## Validation and recovery

- Confirmed 162 indicator configurations and 162 distinct indicators in each processed geography.
- Reconciled the three statistical outputs with the consolidated dataset: 65,311 records.
- Confirmed previously processed statewide and Orange County record counts and reporting classifications were preserved.
- Found no duplicates on the consolidated estimate key.
- Confirmed suppression, caution and reportable classifications for the Ulster test; calculation bounds passed after allowing floating-point tolerance.
- Recovered from a one-observed-category R factor error by retaining reference-defined factor levels, rebuilding the container and redriving the failed state.
- Confirmed successful QuickSight ingestion and dashboard geographic controls.

The 34 runtime warnings from the successful Ulster execution were not individually captured; their causes remain unresolved. Some county design assignments are provisional, and rare responses or missing age strata can produce unreliable estimates. Structural checks and reporting-rule checks do not establish full numerical equivalence to official BRFSS estimates. The next survey cycle is supported by the architecture but has not yet been executed or validated.

## Dashboard

The internal dashboard supports indicator group, indicator, survey year, estimate type, geographic comparison and demographic controls. State pie charts are fixed to New York State, while county pie charts use a single county parameter and dynamic titles. The default comparison is New York State and Orange County. Ulster County can be selected for analysis. County dropdown values are currently maintained manually.

The dashboard is internal only; suppression flags are available to authorized analysts and are not a public-release mechanism. No public dashboard or respondent-level dataset is included.

## Documentation

- [Architecture and orchestration](docs/architecture/README.md)
- [Statistical methodology](docs/statistical-methodology.md)
- [Operational guide](docs/operational-guide.md)
- [New survey-cycle checklist](docs/annual-survey-checklist.md)
- [Validation summary](docs/validation-summary.md)
- [Repository organization and publication checklist](docs/repository-checklist.md)
- [Step Functions definition template](orchestration/step_functions.template.json) — environment-specific identifiers replaced; configure and review before deployment.

## Data access and project scope

Source: New York State Department of Health 2024 BRFSS survey delivery and accompanying survey documentation. The repository is intended to showcase the architecture and analytical methods. Respondent-level files, restricted reference material, credentials, account-specific settings and internal dashboard exports are excluded from the public portfolio. Only share material approved for public disclosure.

This project is intended as a reusable component of a larger Public Health Intelligence Platform, alongside other public health data pipelines.
