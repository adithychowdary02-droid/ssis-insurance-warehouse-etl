# Interview notes

## 60-second pitch

"I built an SSIS project that loads my insurance warehouse. The master
package calls a child package that truncates the Bronze tables and runs
four data flows — flat-file sources straight into OLE DB destinations
with fast load, no transformation, because Bronze should show exactly
what the source sent. Then Execute SQL Tasks run the Silver and Gold
stored procedures, so all the cleansing and modeling logic lives in
tested T-SQL instead of being spread across SSIS transformations.
Server, database, and file path are project parameters, so it deploys
through the SSISDB catalog with environments and runs on a SQL Server
Agent schedule."

## Likely questions

**Why not do the transformations inside SSIS data flows?**
You can, and for row-by-row cleansing with lookups and derived columns
SSIS is fine. I kept transforms in stored procedures because they are
easier to test, review in Git, and run outside SSIS. The trade-off is
less visual lineage inside the package; the gain is one copy of the
logic. In a shop standardized on SSIS transformations I would move the
Silver cleansing into data flows and keep the same layering.

**What happens if one file fails to load?**
The data flow fails, the child package fails, and the precedence
constraint stops the master package before Silver runs. Bronze is
truncated at the start of the child package, so a rerun is clean and
idempotent for that layer. Error outputs on the sources and
destinations are where I would redirect bad rows to an error table
instead of failing the whole file, depending on how strict the source
contract is.

**How do you handle different environments?**
Project parameters for server, database, and base path, mapped to
SSISDB environment variables per environment. No hard-coded connection
strings in packages beyond the design-time defaults.

**Fast load settings?**
OLE DB Destination access mode is table-or-view fast load with
TABLOCK and CHECK_CONSTRAINTS, so inserts are bulk-logged where
possible but constraints still protect the table. Keep-nulls and
keep-identity are off because Bronze is raw text with no identity
columns to preserve.

**How is this scheduled and monitored?**
Deploy the .ispac to SSISDB, schedule master_load_all from SQL Server
Agent, and use catalog logging plus the warehouse audit table the
procedures write to. A failed Agent step plus the catalog execution
report tells you which task failed and why.

**SSIS vs Airflow / dbt?**
Same job, different ecosystems. SSIS fits Microsoft shops: visual
control flow, catalog deployment, Agent scheduling. Airflow and dbt
fit code-first teams. The layering and idempotency ideas carry over;
only the orchestrator changes.
