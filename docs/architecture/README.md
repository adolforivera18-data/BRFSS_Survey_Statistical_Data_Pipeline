# Architecture

## Conceptual pipeline overview

The simplified overview is intended for a nontechnical audience; the detailed diagrams below identify the AWS services.

```mermaid
flowchart TD
    A[NYSDOH survey data and reference files] --> B[Raw and reference data in S3]
    B --> C[Manual Athena preparation and validation]
    C --> D[Request survey year and geography]
    D --> E[Automated statistical processing in R]
    E --> F[Crude, age-adjusted and demographic estimates]
    F --> G[Statistical reliability classification]
    G --> H[Internal analytics dashboard]
```

## End-to-end AWS architecture

![BRFSS end-to-end architecture](brfss_architecture.svg)

Manual preparation is performed when a new survey cycle arrives. The container build path is invoked when its code changes. The runtime path is invoked for each requested geography and year. The three statistical output tables are shared, year-partitioned tables with geography-specific Parquet filenames. The annual manual checklist registers their partitions before processing.

Editable Graphviz source and PNG exports are included alongside the SVGs.

## Container build and execution

![BRFSS container workflow](brfss_container_workflow.svg)

The source ZIP in S3 contains R scripts, Dockerfile and buildspec. CodeBuild creates and pushes the container to ECR. ECS launches the statistical task on Fargate; the container receives the year and geographic area as environment variables, imports data from Athena and writes statistical Parquet outputs to S3. CloudWatch captures task output.

## Step Functions orchestration

![AWS Step Functions console during workflow development](step_functions_console.png)

*Actual AWS console capture during workflow development, showing the input, indicator processing, container execution and statistical output validation branches. This screenshot predates the final consolidation and QuickSight states; the final orchestration is documented below. Replace it with a redacted, full final console graph if available. No recreated Step Functions diagram is needed.*

The saved state-machine definition contains 29 states, including Choice, Pass, Task, Wait, Fail and Succeed states. It is a Standard workflow with an eight-hour configured timeout.

| Sequence | State or group | Responsibility |
|---:|---|---|
| 1 | ValidateExecutionInput | Confirm year and geography are supplied and meet input-type checks |
| 2 | PrepareValidationQuery / ValidateProcessingRequest / RetrieveValidationResults / EvaluateValidationResults | Query the survey-specific recoded table and check five shared result/configuration tables for prior work; reject invalid geography or existing results |
| 3 | GenerateIndicatorDesign | Append the requested geography/year indicator and survey-design configuration from reference tables |
| 4 | RunStatisticalPipeline / ValidateContainerExitCode | Launch the ECS/Fargate R task synchronously; validate its completion |
| 5 | ValidateStatisticalOutputs / RetrieveOutputValidationResults / EvaluateStatisticalOutputs | Verify that crude, age-adjusted and demographic results exist for the request |
| 6 | ConsolidateStatisticalResults | Append the three outputs and calculate RSE, CI half-width, reporting action and explanatory note |
| 7 | PrepareQuickSightRefresh / RefreshQuickSightDataset | Create a unique ingestion identifier and request a full SPICE refresh |
| 8 | WaitForQuickSightRefresh / CheckQuickSightRefresh / EvaluateQuickSightRefresh | Poll refresh status at 30-second intervals; continue waiting while unfinished, fail for failed/cancelled refresh, succeed when completed |

Pass states between major stages capture milestone transitions. Task integrations also fail if an AWS service call fails; a failed ECS task can stop the workflow before its explicit exit-code Choice state.

The workflow was tested using a valid county request, an existing-results request and an invalid-geography request. During the first Ulster run, the statistical task exited with code 1 because of a categorical factor error. After the R correction and container rebuild, the failed execution was redriven from its failed task, without repeating the successful indicator insert. This observed recovery should not be interpreted as guaranteed idempotency for every possible partial-write failure.

A sanitized version of the actual [state-machine definition](../../orchestration/step_functions.template.json) is provided for inspection. It preserves the embedded SQL and orchestration logic but replaces deployment-specific identifiers. It is not a ready-to-run infrastructure deployment.

## Data layout and execution boundary

```text
raw/ny-state/brfss/                       # year-specific source files
reference/ny-state/brfss/
  variable_dictionary/reference_year=YYYY/
  value_mapping/reference_year=YYYY/
  indicator_definition/reference_year=YYYY/
  survey_design/reference_year=YYYY/
  standard_population/                     # shared reference
curated/ny-state/brfss/
  survey_recoded/                          # survey-specific Athena tables
  indicator_design/survey_year=YYYY/
  crude_prevalence/survey_year=YYYY/<geography>.parquet
  age_adjusted_prevalence/survey_year=YYYY/<geography>.parquet
  demographic_prevalence/survey_year=YYYY/<geography>.parquet
  statistical_results/survey_year=YYYY/
automation/ny-state/brfss/brfss-automation.zip
```

This is a logical layout. Use the actual environment-specific table locations for deployment. Raw and recoded schemas are intentionally survey-year-specific. All statistical output tables use a standardized shared schema; Athena queries filter by survey year and geographic area.
