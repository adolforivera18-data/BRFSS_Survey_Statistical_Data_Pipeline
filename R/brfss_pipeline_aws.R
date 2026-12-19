# BRFSS AWS Statistical Pipeline
# Execute data ingestion and statistical processing
# within a single R session

# Record pipeline start time
start_time <- Sys.time()

message("Starting BRFSS statistical pipeline.")


# ============================================================
# SECTION 1: DATA INGESTION
# ============================================================

# Retrieve respondent data and statistical reference tables
source("brfss_data_ingestion_aws.R")


# ============================================================
# SECTION 2: STATISTICAL PROCESSING
# ============================================================

# Construct survey designs, calculate statistical estimates,
# and export completed results to S3
source("brfss_statistical_engine_aws.R")


# ============================================================
# SECTION 3: PIPELINE COMPLETION
# ============================================================

# Record pipeline completion time
end_time <- Sys.time()

# Calculate total execution time in minutes
execution_time <- difftime(
  end_time,
  start_time,
  units = "mins"
)

message("BRFSS statistical pipeline completed successfully.")

message(
  "Total execution time: ",
  round(as.numeric(execution_time), 2),
  " minutes."
)