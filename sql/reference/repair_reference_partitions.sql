-- ============================================================
-- BRFSS Reference Partition Registration
-- Execute after uploading new survey-year reference files
-- Registers newly available reference_year partitions
-- ============================================================

MSCK REPAIR TABLE brfss_db_reference.ref_variable_dictionary;

MSCK REPAIR TABLE brfss_db_reference.ref_value_mapping;

MSCK REPAIR TABLE brfss_db_reference.ref_indicator_definition;

MSCK REPAIR TABLE brfss_db_reference.ref_survey_design;
