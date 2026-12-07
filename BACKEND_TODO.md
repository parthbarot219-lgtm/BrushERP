# BrushERP Backend TODO

- Run `Database/Migrations/20261207_Phase1_MissingModules.sql` once against SQL Server with an approved database backup.
- Run `Database/Migrations/20261207_Phase2_BusinessRules.sql` to install the price, payroll and valuation reports.
- Run `Database/Migrations/20261207_Phase3_DashboardReports.sql` to install the expanded notification generator.
- Keep ERP restore/reset disabled until SQL Server supports a validated full backup-restore API. The current page only validates JSON metadata.
- Never implement or expose "Reset demo data" against real ERP records.
