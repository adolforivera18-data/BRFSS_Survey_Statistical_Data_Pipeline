# Statistical methodology

## Survey inputs and reference-driven processing

The BRFSS is an adult survey. The project uses the 2024 NYSDOH county survey delivery, with 43,913 statewide respondent records and 62 identified county geographies. Statewide processing retains the statewide population; county processing selects the requested county. Respondents with unknown or refused county information are not assigned to a named county.

The reference files define:
- Variable names, labels and data types.
- Response labels, classifications, numeric ranges and missing-value mappings.
- Enabled indicators, eligibility rules, numerator/denominator definitions, and desired output unit.
- State and county survey design assignments, weighting variable, PSU, strata, questionnaire versions, variance configuration and confidence level.
- Standard adult population proportions used for age standardization.

There were 173 indicator definitions in the prepared 2024 registry, of which 162 were enabled. The reference-driven design allows changes between survey years without forcing unlike raw schemas into one table. Some indicator-specific recodes and routing/eligibility decisions still require survey-specific review.

## Complex survey design

The engine constructs and caches survey designs with R's `survey::svydesign()`, using the assigned weight, PSU and strata, nesting setting and applicable questionnaire versions. The configured state designs use the statewide adult or split-sample weights as appropriate; county assignments use the available county weight and version restrictions. Some county split-sample assignments remain provisional under the original-method approach and must be evaluated against the survey documentation before relying on them for substantive conclusions.

The engine sets `options(survey.lonely.psu = "adjust")`. Actual reference assignments and the available weights determine the design applied to each indicator. This is not equivalent to a simple random sample.

The eligible denominator is defined by the configured response classifications and code/range mappings. Missing or ineligible responses are excluded; unknown or refused responses are retained when specifically included in the indicator definition. Consequently, denominators are indicator-specific and are not necessarily the number of all adults or valid substantive responses.

## Prevalence

### Crude

For an eligible response category, conceptual weighted prevalence is:

```text
p (%) = 100 × sum(weight × category membership) / sum(weight)
```

The engine uses `survey::svymean()` with the assigned complex survey design, extracts coefficient and standard error, and derives confidence limits using `confint()` at the configured confidence level (95% in the 2024 workflow). The estimate, standard error and confidence limits are converted to percentage units; unweighted numerator and denominator are retained independently.

### Age-adjusted

Direct age standardization uses the 2000 U.S. standard adult population reference with three age categories:

| Age group | Standard population proportion |
|---|---:|
| 18–44 | 0.530534557 |
| 45–64 | 0.299194019 |
| 65+ | 0.170271424 |

The engine subsets to eligible responses, constructs age categories using the reference ordering, invokes `survey::svystandardize()`, and calculates standardized prevalence and uncertainty with `svymean()` and `confint()`.

Conceptually, a direct standardized estimate combines age-stratum estimates weighted by the standard proportions. Sparse or absent age strata compromise the interpretability of that calculation. A numerical output is not evidence that all required strata were adequately represented. The current engine does not independently verify complete age-stratum support for every estimate; review before use.

### Demographic prevalence

The engine calculates crude domain estimates using `survey::svyby(..., FUN = svymean)`, preserving the survey-design methods and reporting unweighted counts within each demographic category. Demographic results are not age-adjusted.

Breakdowns:
- Age
- Sex
- Race
- Ethnicity
- Combined race/ethnicity
- Income
- Education
- Marital status

The eligible response factor includes reference-defined response levels as well as observed labels. Unobserved categories remain available to the categorical calculation so single-category samples do not cause a contrast error; only observed categories are kept in the resulting estimate tables. This correction was tested on Ulster County, where the original engine failed on BRFSS081.

## Statistical reliability

All values in the following formulas are on the percentage scale:

```text
Relative standard error (%) = 100 × standard error / prevalence
Confidence interval half-width (percentage points) = (upper − lower) / 2
```

A zero prevalence yields undefined RSE rather than division by zero. The Athena consolidation assigns classifications in this order:

| Priority | Action | Implemented condition |
|---:|---|---|
| 1 | Suppress | Unweighted numerator < 6 OR unweighted denominator < 50 |
| 2 | Review | Prevalence, SE, CI half-width or RSE is null/undefined |
| 3 | Caution | CI half-width > 10 percentage points OR RSE > 30% |
| 4 | Reportable | Otherwise |

The rules were implemented for this project using the reporting guidance reviewed during development. These are operational statistical flags, not legal determinations and not proof of survey representativeness. The consolidated table also contains an explanatory reporting note.

Normal-approximation confidence intervals may extend beyond 0–100; stored intervals are not artificially clipped. Zero-width intervals and boundary estimates from very small domains are not necessarily meaningful. For example, Ulster BRFSS081 has an eligible sample of one, yielding a numerical 100% and zero standard error for the observed category; the reporting action is Suppress. It is not a population estimate suitable for release.

## Interpretation and limitations

- A count of estimate records is not a count of people. Multiple response categories and demographic domains come from the same survey.
- Low suppression rates do not establish representativeness; high suppression rates reflect limited statistical reliability under the defined rules.
- Survey weighting cannot eliminate all coverage, nonresponse or selection bias.
- Internal flags are not automatic public disclosure protection. A public version would require explicit suppression/masking, review of complementary disclosure risks and applicable data-use rules.
- Questionnaire routing, age-standardization eligibility and county weighting must be reviewed against each year's documentation.
- The successful Ulster run reported 34 warnings without individual warning text. Warning-level diagnostics and an independent numerical comparison remain future validation work.
- Reference materials should be retained under the relevant data-use restrictions, not automatically republished.
