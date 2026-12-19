# BRFSS AWS Data Ingestion
# Retrieve respondent data and statistical reference tables
# from Athena for automated statistical processing

library(DBI)
library(noctua)


# ============================================================
# SECTION 1: CONFIGURE AWS ENVIRONMENT
# ============================================================

# Define AWS region
region <- "us-east-2"

# Define S3 bucket
bucket <- "publichealth-project-data-lake-152125350281-us-east-2-an"

# Retrieve the survey year supplied by the automation process
survey_year <- as.integer(Sys.getenv("SURVEY_YEAR"))

# Ensure a survey year was supplied
if (is.na(survey_year)) {
  stop("SURVEY_YEAR environment variable must be supplied.")
}

# Retrieve the geographic area supplied by the automation process
geographic_area <- Sys.getenv("GEOGRAPHIC_AREA")

# Ensure a geographic area was supplied
if (geographic_area == "") {
  stop("GEOGRAPHIC_AREA environment variable must be supplied.")
}

message("Processing BRFSS survey year: ", survey_year)
message("Processing geographic area: ", geographic_area)

# Construct the survey-specific recoded Athena table name
recoded_table <- paste0(
  "brfss_db_curated.brfss_survey_recoded_",
  survey_year
)


# ============================================================
# SECTION 2: CONNECT TO ATHENA
# ============================================================

# Establish an Athena connection using AWS IAM role credentials
con <- dbConnect(
  noctua::athena(),
  region_name = region,
  s3_staging_dir = paste0(
    "s3://", bucket, "/athena-results/brfss/"
  ),
  work_group = "primary",
  schema_name = "brfss_db_curated"
)

message("Connected to Athena.")


# ============================================================
# SECTION 3: IMPORT BRFSS DATA
# ============================================================

# Construct the respondent data query for the selected survey year
respondent_query <- paste0(
  "SELECT * FROM ", recoded_table, " ",
  "WHERE survey_year = ", survey_year
)

# Restrict respondent records to the selected county
# Statewide processing retains all respondent records
if (geographic_area != "New York State") {
  respondent_query <- paste0(
    respondent_query,
    " AND county_name = ",
    dbQuoteString(con, geographic_area)
  )
}

# Import respondent records for the selected geographic area
brfss_data <- dbGetQuery(
  con,
  respondent_query
)

message("Respondent records imported: ", nrow(brfss_data))


# Import indicator definitions and survey design instructions
# for the selected survey year and geographic area
brfss_indicator_design <- dbGetQuery(
  con,
  paste0(
    "SELECT * FROM brfss_db_curated.brfss_indicator_design ",
    "WHERE survey_year = ", survey_year, " ",
    "AND geographic_area = ",
    dbQuoteString(con, geographic_area)
  )
)

message(
  "Indicator configurations imported: ",
  nrow(brfss_indicator_design)
)


# Import the 2000 U.S. standard adult population proportions
# used for direct age standardization
brfss_standard_population <- dbGetQuery(
  con,
  "SELECT * FROM brfss_db_reference.ref_standard_population"
)

message("Standard population reference imported.")


# Import BRFSS response mappings for the selected survey year
# Filter both the reference partition and survey year
brfss_value_mapping <- dbGetQuery(
  con,
  paste0(
    "SELECT * FROM brfss_db_reference.ref_value_mapping ",
    "WHERE reference_year = '", survey_year, "' ",
    "AND survey_year = '", survey_year, "'"
  )
)

message(
  "Response mappings imported: ",
  nrow(brfss_value_mapping)
)


# ============================================================
# SECTION 4: CLOSE ATHENA CONNECTION
# ============================================================

# Disconnect after retrieving all required data
dbDisconnect(con)

message("BRFSS data ingestion complete.")