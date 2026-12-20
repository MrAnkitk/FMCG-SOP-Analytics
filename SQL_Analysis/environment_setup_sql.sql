-- Environment Setup - Created Database, Schema and data loded from python script.
SELECT
    current_database() AS database_name,
    current_user AS connected_user,
    version() AS postgresql_version;

-- Create project schema
CREATE SCHEMA IF NOT EXISTS sop;

-- Verify schema creation
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name = 'sop';

SELECT * FROM sop.fact_sales;