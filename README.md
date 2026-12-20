# SSIS Insurance Warehouse ETL

A real SSIS project by **Adithya Madala** that loads an insurance data
warehouse in SQL Server. It is the SSIS companion to my
[SQL Server Insurance Data Warehouse](https://github.com/adithychowdary02-droid/sql-server-insurance-data-warehouse)
project: SSIS handles file ingestion and orchestration, and the tested
T-SQL procedures handle cleansing, modeling, and data-quality checks.

All data is synthetic.

## Packages

```text
master_load_all.dtsx            (entry point)
  |
  |- Execute Package Task  ->  load_bronze.dtsx
  |                              |- Execute SQL Task: truncate Bronze tables
  |                              |- Data Flow: crm_customers.csv        -> bronze.crm_customers
  |                              |- Data Flow: policy_admin_policies.csv -> bronze.policy_admin_policies
  |                              |- Data Flow: claims_system_claims.csv  -> bronze.claims_system_claims
  |                              '- Data Flow: billing_payments.csv      -> bronze.billing_payments
  |- Execute SQL Task: EXEC silver.usp_LoadSilver;
  |- Execute SQL Task: EXEC gold.usp_LoadGold;
  '- Execute SQL Task: row-count checks on the Gold fact tables
```

Design choices, and why:

- **Bronze data flows do no transformation.** Flat File Source goes
  straight to an OLE DB Destination with fast load
  (`TABLOCK, CHECK_CONSTRAINTS`). Raw means raw; if a source file is
  wrong, Bronze shows exactly what arrived.
- **Cleansing lives in T-SQL stored procedures**, not scattered across
  SSIS transformations. That keeps the logic testable in SSMS, versioned
  in Git, and identical whether the load is started from SSIS, SQL
  Server Agent, or by hand.
- **One master package** with precedence constraints, so a Bronze
  failure stops the run before Silver and Gold touch half-loaded data.
- **Project parameters** (`ServerName`, `DatabaseName`, `BasePath` in
  `Project.params`) instead of hard-coded paths, so the same project
  deploys to dev and prod through SSIS catalog environments.

## What you need

- Visual Studio with SQL Server Integration Services Projects
  (SSDT / SSIS extension)
- SQL Server with the `InsuranceDataWarehouse` database from the companion
  warehouse repo (run its scripts `00` to `09` first; they create the
  Bronze/Silver/Gold schemas and the `silver.usp_LoadSilver` /
  `gold.usp_LoadGold` procedures this project calls)
- The sample CSVs in `datasets/` copied to the folder named by the
  `BasePath` parameter (default `C:\SSISData\datasets`)

## Run it

1. Open `SSISInsuranceWarehouseETL.sln` in Visual Studio.
2. In `load_bronze.dtsx`, check the four flat-file connection managers
   point at your CSV folder, and `WarehouseDB` points at your SQL
   Server instance and `InsuranceDataWarehouse`. Adjust `Project.params` if your
   server or folder differs. The first time you open the packages,
   SSDT may refresh component metadata against your database — accept
   the refresh and save.
3. Right-click `master_load_all.dtsx` and choose **Execute Package**.
4. Verify in SSMS:

```sql
SELECT COUNT(*) FROM bronze.crm_customers;
SELECT COUNT(*) FROM gold.fact_claims;
SELECT * FROM gold.vw_claims_by_month ORDER BY claim_month;
```

## Deploy and schedule

Build the project to produce the `.ispac`, deploy it to the SSISDB
catalog, create an environment with your `ServerName` / `DatabaseName`
/ `BasePath` values, then schedule `master_load_all.dtsx` from a SQL
Server Agent job (SSIS package step) — for example nightly at 02:00,
matching the T-SQL Agent job in the companion repo. Use catalog
logging so failed runs leave an execution report, not just a red X.

## Honest status

The packages in this repo are complete SSIS package XML
(control flow, data flows, connection managers, precedence
constraints, project parameters) and the XML is validated. They have
not yet been executed end-to-end in SSDT by the author; the first run
on a real SQL Server instance is the verification step, and any
metadata refresh SSDT asks for on first open should be saved back to
the repo.

## Resume points

- Built an SSIS project (master + child packages) that loads four
  source CSVs into a SQL Server Bronze layer with flat-file sources,
  OLE DB fast-load destinations, and precedence-constraint control
  flow.
- Orchestrated Silver/Gold T-SQL stored procedures from SSIS Execute
  SQL Tasks, keeping transformation logic in tested procedures instead
  of duplicating it in package transformations.
- Parameterized server, database, and file-path settings with SSIS
  project parameters for deployment through the SSISDB catalog and
  SQL Server Agent scheduling.
