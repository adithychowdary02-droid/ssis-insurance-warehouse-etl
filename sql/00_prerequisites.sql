/*
    Prerequisites for the SSIS packages in this repo.

    The packages load into the InsuranceDataWarehouse database built by the
    companion project:
      https://github.com/adithychowdary02-droid/sql-server-insurance-data-warehouse

    Run that repo's scripts 00_create_database.sql through
    09_master_load.sql first. They create:
      - bronze.crm_customers, bronze.policy_admin_policies,
        bronze.claims_system_claims, bronze.billing_payments
        (the OLE DB destinations in load_bronze.dtsx)
      - silver.usp_LoadSilver and gold.usp_LoadGold
        (called by master_load_all.dtsx)
      - gold.fact_claims and gold.fact_premium_payments
        (checked at the end of master_load_all.dtsx)

    Quick check that everything the packages need exists:
*/
USE InsuranceDataWarehouse;
GO

SELECT
    OBJECT_ID('bronze.crm_customers')          AS bronze_customers,
    OBJECT_ID('bronze.policy_admin_policies')  AS bronze_policies,
    OBJECT_ID('bronze.claims_system_claims')   AS bronze_claims,
    OBJECT_ID('bronze.billing_payments')       AS bronze_payments,
    OBJECT_ID('silver.usp_LoadSilver')         AS silver_proc,
    OBJECT_ID('gold.usp_LoadGold')             AS gold_proc,
    OBJECT_ID('gold.fact_claims')              AS gold_fact_claims,
    OBJECT_ID('gold.fact_premium_payments')    AS gold_fact_payments;
-- Every column should be non-NULL before executing master_load_all.dtsx.
GO
