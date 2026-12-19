# Repository organization and publication checklist

Suggested repository name: `BRFSS_Statistical_Data_Pipeline`. The documentation package can be merged into the project repository; it does not replace the deployed AWS project or the original statistical analysis.

## Proposed organization

```text
BRFSS_Statistical_Data_Pipeline/
├── README.md
├── .gitignore
├── docs/
│   ├── architecture/
│   │   ├── README.md
│   │   ├── brfss_architecture.svg / .png / .dot
│   │   ├── brfss_container_workflow.svg / .png / .dot
│   │   └── step_functions_console.png
│   ├── figures/                # Original reliability chart (PNG and SVG)
│   ├── statistical-methodology.md
│   ├── operational-guide.md
│   ├── annual-survey-checklist.md
│   ├── validation-summary.md
│   └── repository-checklist.md
├── orchestration/
│   └── step_functions.template.json
├── R/                          # Add reviewed R source files
├── sql/                        # Add reviewed year-specific and shared SQL
├── container/                  # Add reviewed Dockerfile and buildspec
└── data/reference/             # Optional, only public-approved reference files
```

The last four folders are proposed locations for source files you already have. They are not populated in this documentation package. Keep the original deployable source ZIP layout unchanged unless its Dockerfile/buildspec paths are deliberately updated and retested; the GitHub layout is a portfolio organization, not a replacement deployment artifact.

## Before publishing

- [ ] Create the repository, preferably private until the final review is complete.
- [ ] Copy the documentation package into the repository root.
- [x] Include the final AWS state-machine execution graph (successful path and failure branches).
- [ ] Review the screenshot and other visuals for any sensitive metadata before public release.
- [ ] Add the final AWS-specific R ingestion, statistical engine and pipeline runner, plus the Dockerfile and buildspec. Include the corrected factor implementation.
- [ ] Add the survey-specific Athena ingestion and recoding SQL, reusable indicator-design/consolidation SQL, and validation queries as appropriate.
- [ ] Remove or replace actual account IDs, bucket names, ECR URI, dataset ID, subnet IDs, security-group IDs and other deployment-specific settings. Keep a parameterized or clearly labeled template. The included orchestration template already substitutes these known identifiers.
- [ ] Add only reference files explicitly authorized for redistribution. A file being used internally or derived from a survey does not itself establish permission to publish it.
- [ ] Verify that no raw/recoded respondent-level data, restricted outputs, internal dashboard exports, private documents, passwords, access keys, tokens, AWS profile files or source ZIPs are tracked.
- [ ] Inspect Git history as well as the working tree for sensitive files. A .gitignore cannot remove files already committed.
- [ ] Confirm README relative links and image rendering.
- [ ] Decide whether a license is appropriate, subject to ownership and employer/data-use requirements. Do not apply an open-source license to material you lack authority to license.
- [ ] Review the repository, make it public only after the appropriate permission review, and add its link to the portfolio.

No repository has been created, committed or published by this documentation package.
