# BRFSS Statistical Pipeline
# AWS container execution environment

# Match our existing R development environment
FROM rocker/r-ver:4.2.2

# Install required Linux system dependencies
RUN apt-get update && apt-get install -y \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    libicu-dev \
    cmake \
    && rm -rf /var/lib/apt/lists/*

# Enable Arrow S3 support
ENV ARROW_S3=ON
ENV LIBARROW_BINARY=TRUE

# Install required R packages
RUN Rscript -e "install.packages( \
    c('DBI', 'noctua', 'survey', 'srvyr', 'dplyr', 'arrow'), \
    repos='https://cloud.r-project.org')"

# Define the container working directory
WORKDIR /app

# Copy the AWS automation scripts
COPY brfss_data_ingestion_aws.R .
COPY brfss_statistical_engine_aws.R .
COPY brfss_pipeline_aws.R .

# Define the AWS region
ENV AWS_REGION=us-east-2
ENV AWS_DEFAULT_REGION=us-east-2

# Execute the BRFSS statistical pipeline
CMD ["Rscript", "brfss_pipeline_aws.R"]