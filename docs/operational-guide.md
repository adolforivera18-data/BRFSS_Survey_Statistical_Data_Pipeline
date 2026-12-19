# Operational guide

## When to run each workflow

| Event | Action |
|---|---|
| New survey delivery | Complete the [annual survey checklist](annual-survey-checklist.md) manually |
| New or changed R code, Dockerfile or buildspec | Rebuild the container |
| New geography in a prepared survey year | Start the existing state machine with the requested year and geography |
| Failed execution | Investigate the failed stage, inspect writes and determine safe recovery before redrive or restart |
| Dashboard layout/control changes | Edit the QuickSight analysis, validate controls, publish only to authorized audiences |

The survey is not a continuously arriving transaction stream. Avoid scheduled reprocessing of completed survey cycles: compute on demand.

## Container build

1. Maintain the AWS-specific R scripts separately from the original local statistical validation analysis.
2. Save the changes and package the project source at the ZIP root, including the Dockerfile, buildspec and the three R pipeline scripts. Exclude respondent data, credentials and IDE metadata.
3. Name the ZIP `brfss-automation.zip` and upload it to `automation/ny-state/brfss/` in the authorized S3 bucket.
4. Run the existing CodeBuild project. Confirm the build succeeded and the expected image was pushed to ECR.
5. Confirm the ECS task definition refers to the intended image/tag and settings. Record the image digest and source revision for reproducibility; the current implementation uses a mutable latest tag.
6. For a new environment or substantive code change, use the R smoke test or ingestion-only command override as appropriate. Remove overrides for a full pipeline execution.

The tested Fargate task used 1 vCPU, 4 GiB memory, 20 GiB ephemeral storage and x86-64 architecture. Right-size for larger analyses rather than assuming this allocation is optimal.

## Start a statistical analysis

Prerequisites: validated survey-specific recoded table, matching reference partitions, three registered annual output partitions, shared standardized target tables, available ECR image, appropriate IAM roles and working QuickSight dataset.

In the Step Functions console, open the existing Standard state machine. Supply the survey year as a number and the exact geography label as a string:

```json
{
  "survey_year": 2024,
  "geographic_area": "Ulster County"
}
```

This is a documented historical test; existing results will be rejected on a new execution. For new analysis, select a valid geography that has not already been processed.

The state machine validates the request, generates the indicator design, runs R, verifies output counts, consolidates and refreshes SPICE. No Lambda function is required for the current workflow. It is intentionally triggered on demand.

## Monitor

- Step Functions: inspect execution event history and failed states.
- ECS: check task status, exit code, image digest and environment overrides.
- CloudWatch: inspect the statistical log, including import counts, indicator progress and the three Parquet export messages.
- Athena: reconcile the three result tables and consolidated table; query reporting actions and duplicate keys.
- QuickSight: verify the full refresh status and inspect the analysis before publishing dashboard updates.

The automatic output gate checks that each of the three output tables has rows. It is not a complete statistical validation. Follow the [validation summary](validation-summary.md) for additional checks.

## Failure and duplicate handling

The request validation rejects existing rows for the year/geography in any of five tables: indicator design, crude prevalence, age-adjusted prevalence, demographic prevalence and the consolidated results table.

If a task fails:
1. Stop and identify the failed state and error. Inspect logs.
2. Determine whether the state wrote any data before failing, including Athena INSERT results or partial Parquet exports.
3. Correct the underlying defect. Rebuild the container if source changed.
4. If the failed Standard execution is eligible for redrive and the operation is safe to repeat, redrive it rather than starting a fresh request. Confirm the task uses the intended image; verify the input, state-machine version and prior writes.
5. Reconcile outputs and check duplicates after recovery.

The Ulster case was successfully redriven after the factor correction; the indicator insert had previously completed. A new execution would have encountered the duplicate gate.

Do not indiscriminately delete annual partitions or restart an execution after a partial append. If recovery requires cleanup, inspect the S3 object paths and affected catalog records, preserve backups, and target only the impacted year/geography. A partial consolidation can cause duplicates if retried without checking. The duplicate check is not a concurrency lock: avoid simultaneous requests for the same year/geography.

If only the dashboard refresh failed, investigate or repeat the refresh without generating another set of statistical rows. Verify SPICE status before declaring the reporting stage successful.

## Dashboard controls and access

The default comparison is New York State and Orange County. Additional processed counties can be enabled in the multi-select geography control. A separate single-value parameter controls the two county pie charts and their titles; maintain its allowed values when adding a county. State pie charts remain fixed.

The internal table exposes statistical reliability actions to authorized staff. Public release is out of scope. Do not publish sensitive rows, raw survey responses, internal screenshots or unreviewed small-cell values externally.

## Remaining operational safeguards

- Capture individual R warnings in future builds and review them.
- Test new survey years when their data becomes available.
- Pin image versions/digests for repeatable deployment and record reference versions.
- Validate county/split weight assignments and sparse age-standardized estimates before substantive use.
- Check least-privilege IAM and data-sharing obligations; do not publish actual roles, live resource identifiers or credentials.
