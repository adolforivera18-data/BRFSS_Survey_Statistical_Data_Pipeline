# BRFSS Statistical Engine
# Calculate weighted prevalence and unweighted frequencies
# using BRFSS survey data and reference instructions
library(survey)
library(srvyr)
library(dplyr)
library(arrow)

options(survey.lonely.psu = "adjust")


# SECTION 1: CREATE SURVEY DESIGNS

# Retrieve unique survey design configurations
survey_designs <- brfss_indicator_design %>%
  distinct(survey_design_id, .keep_all = TRUE)

# Create a list to store the survey design objects
brfss_surveys <- list()

# Create each survey design using the reference instructions
for (i in seq_len(nrow(survey_designs))) {
  
  current_design <- survey_designs[i, ]
  
  # Use the geographic population already selected during ingestion
  survey_data <- brfss_data
  
  # Select respondents belonging to the appropriate
  # questionnaire versions
  if (current_design$eligible_versions != "all") {
    
    eligible_versions <- strsplit(
      current_design$eligible_versions,
      ";",
      fixed = TRUE
    )[[1]]
    
    survey_data <- survey_data %>%
      filter(
        as.character(
          .data[[current_design$version_column]]
        ) %in% eligible_versions
      )
  }
  
  # Construct and store the survey design using the
  # assigned weights, PSU and strata
  brfss_surveys[[current_design$survey_design_id]] <- svydesign(
    ids = reformulate(current_design$psu_column),
    strata = reformulate(current_design$strata_column),
    weights = reformulate(current_design$weight_column),
    data = survey_data,
    nest = current_design$nest
  )
}
# SECTION 2: CALCULATE CRUDE PREVALENCE

calculate_crude_prevalence <- function(indicator) {
  
  # Retrieve the previously constructed survey design
  survey_design <- brfss_surveys[[indicator$survey_design_id]]
  
  # Retrieve original response codes and formatted answers
  response_codes <- trimws(as.character(
    survey_design$variables[[indicator$source_variable]]
  ))
  
  responses <- as.character(
    survey_design$variables[[indicator$response_column]]
  )
  
  # Retrieve response classifications from the reference table
  response_mapping <- brfss_value_mapping %>%
    filter(
      tolower(variable_name) == indicator$source_variable,
      survey_year == indicator$survey_year
    )
  
  # Identify response classifications included in the denominator
  included_classes <- strsplit(
    indicator$included_response_classifications,
    ";",
    fixed = TRUE
  )[[1]]
  
  # Identify eligible responses using the reference codes and ranges
  eligible <- rep(FALSE, length(response_codes))
  
  for (j in seq_len(nrow(response_mapping))) {
    
    mapping <- response_mapping[j, ]
    
    if (mapping$response_classification %in% included_classes) {
      
      range_min <- suppressWarnings(as.numeric(mapping$range_min))
      range_max <- suppressWarnings(as.numeric(mapping$range_max))
      
      if (!is.na(range_min) && !is.na(range_max)) {
        
        numeric_codes <- suppressWarnings(
          as.numeric(response_codes)
        )
        
        eligible <- eligible |
          (!is.na(numeric_codes) &
             numeric_codes >= range_min &
             numeric_codes <= range_max)
        
      } else {
        
        eligible <- eligible |
          response_codes %in% mapping$response_code
      }
    }
  }
  
  # Exclude responses outside the indicator's defined denominator
  responses[!eligible | is.na(responses) |
              trimws(responses) == ""] <- NA
  
  # Store eligible formatted responses in the survey design
  # Preserve eligible response categories from the reference mapping,
  # even when only one category is observed in the selected area.
  response_levels <- sort(unique(c(
    responses,
    response_mapping$response_label[
      response_mapping$response_classification %in% included_classes
    ]
  )))

  survey_design$variables$analysis_response <- factor(
    responses,
    levels = response_levels
  )
  
  # Calculate unweighted frequencies for each response category
  unweighted_counts <- table(
    survey_design$variables$analysis_response
  )
  
  # Calculate weighted crude prevalence and standard errors
  crude_prevalence <- svymean(
    ~analysis_response,
    design = survey_design,
    na.rm = TRUE
  )
  
  # Calculate 95% confidence intervals
  prevalence_ci <- confint(
    crude_prevalence,
    level = indicator$confidence_level
  )
  
  # Combine indicator information and statistical results
  results <- data.frame(
    survey_year = indicator$survey_year,
    geographic_level = indicator$geographic_level,
    geographic_area = indicator$geographic_area,
    indicator_id = indicator$indicator_id,
    indicator_group = indicator$indicator_group,
    indicator_title = indicator$indicator_title,
    source_variable = indicator$source_variable,
    response_category = names(unweighted_counts),
    estimate_type = "Crude",
    unweighted_numerator = as.integer(unweighted_counts),
    unweighted_denominator = sum(unweighted_counts),
    prevalence = as.numeric(coef(crude_prevalence)) * 100,
    standard_error = as.numeric(SE(crude_prevalence)) * 100,
    ci_lower = prevalence_ci[, 1] * 100,
    ci_upper = prevalence_ci[, 2] * 100,
    survey_design_id = indicator$survey_design_id,
    assignment_status = indicator$assignment_status,
    row.names = NULL
  )
  
  # Retain observed response categories in the results table.
  results <- results %>%
    filter(unweighted_numerator > 0)

  return(results)
}
# SECTION 3: PROCESS ALL INDICATORS

# Create a list to store individual indicator dataframes
crude_results <- vector(
  "list",
  nrow(brfss_indicator_design)
)

# Calculate crude prevalence for every indicator
# for the selected geographic area
for (i in seq_len(nrow(brfss_indicator_design))) {
  
  current_indicator <- brfss_indicator_design[i, ]
  
  # Display processing progress
  message(
    i, "/", nrow(brfss_indicator_design),
    " - ", current_indicator$indicator_id,
    " - ", current_indicator$geographic_area
  )
  
  # Calculate and store indicator results
  crude_results[[i]] <- calculate_crude_prevalence(
    current_indicator
  )
}

# Combine all indicator dataframes into one large dataframe
brfss_crude_prevalence <- bind_rows(crude_results)





# SECTION 4: CALCULATE AGE-ADJUSTED PREVALENCE

# Arrange the standard population in ascending age group order
brfss_standard_population <- brfss_standard_population %>%
  arrange(as.integer(age_group_order))

# Retrieve the 2000 U.S. standard adult population proportions
standard_population <- as.numeric(
  brfss_standard_population$standard_proportion
)


calculate_age_adjusted_prevalence <- function(indicator) {
  
  # Retrieve the previously constructed survey design
  survey_design <- brfss_surveys[[indicator$survey_design_id]]
  
  # Retrieve original response codes and formatted answers
  response_codes <- trimws(as.character(
    survey_design$variables[[indicator$source_variable]]
  ))
  
  responses <- as.character(
    survey_design$variables[[indicator$response_column]]
  )
  
  # Retrieve response classifications from the reference table
  response_mapping <- brfss_value_mapping %>%
    filter(
      tolower(variable_name) == indicator$source_variable,
      survey_year == indicator$survey_year
    )
  
  # Identify response classifications included in the denominator
  included_classes <- strsplit(
    indicator$included_response_classifications,
    ";",
    fixed = TRUE
  )[[1]]
  
  # Identify eligible responses using reference codes and ranges
  eligible <- rep(FALSE, length(response_codes))
  
  for (j in seq_len(nrow(response_mapping))) {
    
    mapping <- response_mapping[j, ]
    
    if (mapping$response_classification %in% included_classes) {
      
      range_min <- suppressWarnings(as.numeric(mapping$range_min))
      range_max <- suppressWarnings(as.numeric(mapping$range_max))
      
      if (!is.na(range_min) && !is.na(range_max)) {
        
        numeric_codes <- suppressWarnings(
          as.numeric(response_codes)
        )
        
        eligible <- eligible |
          (!is.na(numeric_codes) &
             numeric_codes >= range_min &
             numeric_codes <= range_max)
        
      } else {
        
        eligible <- eligible |
          response_codes %in% mapping$response_code
      }
    }
  }
  
  # Exclude responses outside the indicator's defined denominator
  responses[!eligible | is.na(responses) |
              trimws(responses) == ""] <- NA
  
  # Store eligible formatted responses in the survey design
  # Preserve eligible response categories from the reference mapping,
  # even when only one category is observed in the selected area.
  response_levels <- sort(unique(c(
    responses,
    response_mapping$response_label[
      response_mapping$response_classification %in% included_classes
    ]
  )))

  survey_design$variables$analysis_response <- factor(
    responses,
    levels = response_levels
  )
  
  # Restrict the survey design to eligible respondents
  survey_design <- subset(
    survey_design,
    !is.na(analysis_response)
  )
  
  # Create ordered age categories corresponding to the
  # standard population reference table
  survey_design$variables$standard_age_group <- factor(
    survey_design$variables$age_group_order,
    levels = as.integer(
      brfss_standard_population$age_group_order
    )
  )
  
  # Calculate unweighted frequencies for each response category
  unweighted_counts <- table(
    survey_design$variables$analysis_response
  )
  
  # Apply direct age standardization using the
  # 2000 U.S. standard adult population
  age_adjusted_survey <- svystandardize(
    survey_design,
    by = ~standard_age_group,
    over = ~1,
    population = standard_population
  )
  
  # Calculate age-adjusted prevalence and standard errors
  age_adjusted_prevalence <- svymean(
    ~analysis_response,
    design = age_adjusted_survey,
    na.rm = TRUE
  )
  
  # Calculate 95% confidence intervals
  prevalence_ci <- confint(
    age_adjusted_prevalence,
    level = indicator$confidence_level
  )
  
  # Combine indicator information and statistical results
  results <- data.frame(
    survey_year = indicator$survey_year,
    geographic_level = indicator$geographic_level,
    geographic_area = indicator$geographic_area,
    indicator_id = indicator$indicator_id,
    indicator_group = indicator$indicator_group,
    indicator_title = indicator$indicator_title,
    source_variable = indicator$source_variable,
    response_category = names(unweighted_counts),
    estimate_type = "Age-adjusted",
    unweighted_numerator = as.integer(unweighted_counts),
    unweighted_denominator = sum(unweighted_counts),
    prevalence = as.numeric(coef(age_adjusted_prevalence)) * 100,
    standard_error = as.numeric(SE(age_adjusted_prevalence)) * 100,
    ci_lower = prevalence_ci[, 1] * 100,
    ci_upper = prevalence_ci[, 2] * 100,
    survey_design_id = indicator$survey_design_id,
    assignment_status = indicator$assignment_status,
    row.names = NULL
  )
  
  # Retain observed response categories in the results table.
  results <- results %>%
    filter(unweighted_numerator > 0)

  return(results)
}

# SECTION 5: PROCESS AGE-ADJUSTED INDICATORS

# Select all indicators for age-adjusted prevalence calculations
age_adjusted_indicators <- brfss_indicator_design

# Create a list to store individual indicator dataframes
age_adjusted_results <- vector(
  "list",
  nrow(age_adjusted_indicators)
)

# Calculate age-adjusted prevalence for each indicator
# for the selected geographic area
for (i in seq_len(nrow(age_adjusted_indicators))) {
  
  current_indicator <- age_adjusted_indicators[i, ]
  
  # Display processing progress
  message(
    i, "/", nrow(age_adjusted_indicators),
    " - ", current_indicator$indicator_id,
    " - ", current_indicator$geographic_area
  )
  
  # Calculate and store age-adjusted indicator results
  age_adjusted_results[[i]] <-
    calculate_age_adjusted_prevalence(current_indicator)
}

# Combine all age-adjusted indicator dataframes
brfss_age_adjusted_prevalence <- bind_rows(
  age_adjusted_results
)



# ============================================================
# SECTION 6: CALCULATE DEMOGRAPHIC PREVALENCE
# ============================================================

# Define demographic categories and their corresponding
# columns in the recoded BRFSS dataset.

demographic_variables <- c(
  "Age" = "age_group",
  "Sex" = "sex_label",
  "Race" = "race_label",
  "Ethnicity" = "ethnicity_label",
  "Race/Ethnicity" = "race_ethnicity_label",
  "Income" = "income_label",
  "Education" = "education_group",
  "Marital Status" = "marital_status_group"
)

calculate_demographic_prevalence <- function(
    indicator,
    demographic_type,
    demographic_column
) {
  
  # Retrieve the appropriate complex survey design.
  
  survey_design <- brfss_surveys[[indicator$survey_design_id]]
  
  # Retrieve original response codes and recoded response labels.
  
  response_codes <- trimws(as.character(
    survey_design$variables[[indicator$source_variable]]
  ))
  
  responses <- as.character(
    survey_design$variables[[indicator$response_column]]
  )
  
  # Retrieve response mappings for the selected indicator.
  
  response_mapping <- brfss_value_mapping %>%
    filter(
      tolower(variable_name) == indicator$source_variable,
      survey_year == indicator$survey_year
    )
  
  # Identify response classifications included in the analysis.
  
  included_classes <- strsplit(
    indicator$included_response_classifications,
    ";",
    fixed = TRUE
  )[[1]]
  
  # Identify eligible survey responses.
  
  eligible <- rep(FALSE, length(response_codes))
  
  for (j in seq_len(nrow(response_mapping))) {
    
    mapping <- response_mapping[j, ]
    
    if (mapping$response_classification %in% included_classes) {
      
      range_min <- suppressWarnings(as.numeric(mapping$range_min))
      range_max <- suppressWarnings(as.numeric(mapping$range_max))
      
      if (!is.na(range_min) && !is.na(range_max)) {
        
        numeric_codes <- suppressWarnings(
          as.numeric(response_codes)
        )
        
        eligible <- eligible |
          (
            !is.na(numeric_codes) &
              numeric_codes >= range_min &
              numeric_codes <= range_max
          )
        
      } else {
        
        eligible <- eligible |
          response_codes %in% mapping$response_code
        
      }
    }
  }
  
  # Exclude ineligible and missing responses.
  
  responses[
    !eligible |
      is.na(responses) |
      trimws(responses) == ""
  ] <- NA
  
  # Assign response and demographic variables to the survey design.
  
  # Preserve eligible response categories from the reference mapping,
  # even when only one category is observed in the selected area.
  response_levels <- sort(unique(c(
    responses,
    response_mapping$response_label[
      response_mapping$response_classification %in% included_classes
    ]
  )))

  survey_design$variables$analysis_response <- factor(
    responses,
    levels = response_levels
  )
  
  survey_design$variables$analysis_demographic <- as.character(
    survey_design$variables[[demographic_column]]
  )
  
  # Restrict the survey design to eligible respondents
  # with a nonmissing demographic classification.
  
  demographic_survey <- subset(
    survey_design,
    !is.na(analysis_response) &
      !is.na(analysis_demographic) &
      trimws(analysis_demographic) != ""
  )
  
  # Calculate unweighted response counts within each
  # demographic category.
  
  unweighted_counts <- table(
    demographic_survey$variables$analysis_demographic,
    demographic_survey$variables$analysis_response
  )
  
  # Calculate survey-weighted crude prevalence, standard errors
  # and mean-based confidence intervals by demographic category.
  #
  # Demographic estimates are not age-adjusted because sparse
  # demographic and age combinations may prevent reliable
  # direct age standardization.
  
  demographic_prevalence <- svyby(
    ~analysis_response,
    ~analysis_demographic,
    design = demographic_survey,
    FUN = svymean,
    na.rm = TRUE,
    vartype = c("se", "ci"),
    level = indicator$confidence_level
  )
  
  # Extract weighted prevalence, standard errors
  # and confidence intervals.
  
  prevalence_values <- coef(demographic_prevalence)
  
  # Convert the standard error dataframe into a numeric matrix.
  
  standard_errors <- as.matrix(SE(demographic_prevalence))
  
  confidence_intervals <- confint(
    demographic_prevalence,
    level = indicator$confidence_level
  )
  
  # Retrieve demographic and response categories.
  
  demographic_categories <- as.character(
    demographic_prevalence$analysis_demographic
  )
  
  response_categories <- levels(
    demographic_survey$variables$analysis_response
  )
  
  # Convert statistical results from wide format to long format.
  # Each row represents one demographic and response combination.
  
  demographic_results <- expand.grid(
    demographic_category = demographic_categories,
    response_category = response_categories,
    stringsAsFactors = FALSE
  )
  
  # Assign the calculated statistical estimates.
  
  demographic_results$prevalence <- as.numeric(
    prevalence_values
  ) * 100
  
  demographic_results$standard_error <- as.numeric(
    standard_errors
  ) * 100
  
  demographic_results$ci_lower <-
    confidence_intervals[, 1] * 100
  
  demographic_results$ci_upper <-
    confidence_intervals[, 2] * 100
  
  # Assign unweighted numerators and denominators.
  
  demographic_results$unweighted_numerator <- as.integer(
    unweighted_counts[
      cbind(
        match(
          demographic_results$demographic_category,
          rownames(unweighted_counts)
        ),
        match(
          demographic_results$response_category,
          colnames(unweighted_counts)
        )
      )
    ]
  )
  
  demographic_results$unweighted_denominator <- as.integer(
    rowSums(unweighted_counts)[
      demographic_results$demographic_category
    ]
  )
  
  # Retain observed response categories, consistent with
  # the original demographic output.
  
  demographic_results <- demographic_results %>%
    filter(unweighted_numerator > 0)
  
  # Construct the final demographic prevalence dataframe.
  
  results <- data.frame(
    survey_year = indicator$survey_year,
    geographic_level = indicator$geographic_level,
    geographic_area = indicator$geographic_area,
    indicator_id = indicator$indicator_id,
    indicator_group = indicator$indicator_group,
    indicator_title = indicator$indicator_title,
    source_variable = indicator$source_variable,
    response_category = demographic_results$response_category,
    estimate_type = "Crude",
    unweighted_numerator =
      demographic_results$unweighted_numerator,
    unweighted_denominator =
      demographic_results$unweighted_denominator,
    prevalence = demographic_results$prevalence,
    standard_error = demographic_results$standard_error,
    ci_lower = demographic_results$ci_lower,
    ci_upper = demographic_results$ci_upper,
    survey_design_id = indicator$survey_design_id,
    assignment_status = indicator$assignment_status,
    demographic_type = demographic_type,
    demographic_category =
      demographic_results$demographic_category,
    row.names = NULL
  )
  
  return(results)
}

# ============================================================
# SECTION 7: PROCESS DEMOGRAPHIC PREVALENCE
# ============================================================

# Calculate the total number of indicator and demographic
# combinations to be processed.

total_demographic_calculations <-
  nrow(brfss_indicator_design) * length(demographic_variables)

# Create a list to store the demographic prevalence results.

demographic_results <- vector(
  "list",
  total_demographic_calculations
)

# Initialize the calculation counter.

calculation_number <- 0

# Process every indicator for the selected geographic area.

for (i in seq_len(nrow(brfss_indicator_design))) {
  
  current_indicator <- brfss_indicator_design[i, ]
  
  # Process each demographic type for the selected indicator.
  
  for (demographic_type in names(demographic_variables)) {
    
    calculation_number <- calculation_number + 1
    
    # Retrieve the corresponding demographic column.
    
    demographic_column <- demographic_variables[[demographic_type]]
    
    # Display calculation progress.
    
    message(
      calculation_number, "/",
      total_demographic_calculations, " - ",
      current_indicator$indicator_id, " - ",
      current_indicator$geographic_area, " - ",
      demographic_type
    )
    
    # Calculate survey-weighted crude demographic prevalence.
    
    demographic_results[[calculation_number]] <-
      calculate_demographic_prevalence(
        indicator = current_indicator,
        demographic_type = demographic_type,
        demographic_column = demographic_column
      )
  }
}

# Combine all demographic results into one dataframe.

brfss_demographic_prevalence <- bind_rows(demographic_results)


# ============================================================
# SECTION 8: EXPORT STATISTICAL RESULTS TO S3
# ============================================================

# Define the S3 bucket
bucket <- "publichealth-project-data-lake-152125350281-us-east-2-an"

# Define the base S3 location for statistical results
export_path <- paste0(
  "s3://", bucket, "/curated/ny-state/brfss/"
)

# Construct a geography-specific Parquet filename
# Example: Orange County becomes orange_county.parquet
geographic_filename <- paste0(
  gsub(" ", "_", tolower(geographic_area), fixed = TRUE),
  ".parquet"
)

# Export crude prevalence
write_parquet(
  brfss_crude_prevalence %>% select(-survey_year),
  paste0(
    export_path,
    "crude_prevalence/",
    "survey_year=", survey_year, "/",
    geographic_filename
  )
)

message("Crude prevalence successfully exported to S3.")

# Export age-adjusted prevalence
write_parquet(
  brfss_age_adjusted_prevalence %>% select(-survey_year),
  paste0(
    export_path,
    "age_adjusted_prevalence/",
    "survey_year=", survey_year, "/",
    geographic_filename
  )
)

message("Age-adjusted prevalence successfully exported to S3.")

# Export demographic prevalence
write_parquet(
  brfss_demographic_prevalence %>% select(-survey_year),
  paste0(
    export_path,
    "demographic_prevalence/",
    "survey_year=", survey_year, "/",
    geographic_filename
  )
)

message("Demographic prevalence successfully exported to S3.")

message("BRFSS statistical processing complete.")