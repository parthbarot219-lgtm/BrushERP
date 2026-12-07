# BrushERP

ERP foundation for Siddhi Swastik Brush. The solution contains an Angular admin app, a .NET 8 API using Dapper, and Microsoft SQL Server scripts for manual execution in SSMS.

## Projects

- `brusherp_web/` — Angular standalone admin application.
- `brusherp_api/` — API host, data access, repository and service projects.
- `Database/` — SQL Server schema, stored procedures, seed, and rollback scripts.

## Development prerequisites

- .NET 8 SDK
- Node.js supported by Angular 22 and npm
- SQL Server Database Engine; SSMS can be used to inspect and run scripts
- Node.js 24.15 or newer in the 24.x line (required by the selected Angular 22 release)

Set the API connection string with user secrets or the `ConnectionStrings__DefaultConnection` environment variable. A safe Windows Authentication example is in `brusherp_api/BrushERP.API/appsettings.json`. Configure a random `Authentication:SecretKey` of at least 32 bytes and a development username/password through .NET user secrets or environment variables. The API's sample login is available only in the Development environment.

Example local setup (choose your own username, password, SQL connection and random signing key):

```powershell
dotnet user-secrets init --project brusherp_api/BrushERP.API
dotnet user-secrets set "DevelopmentAdmin:Username" "owner" --project brusherp_api/BrushERP.API
dotnet user-secrets set "DevelopmentAdmin:Password" "<your-local-password>" --project brusherp_api/BrushERP.API
dotnet user-secrets set "Authentication:SecretKey" "<random-key-of-at-least-32-bytes>" --project brusherp_api/BrushERP.API
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "<your-SQL-Server-connection-string>" --project brusherp_api/BrushERP.API
```

## Database setup

Read `Database/README.md`. Review and run scripts manually in SSMS in the listed order. The API does not run migrations or execute setup scripts automatically.

## Run

1. Configure SQL Server and run the database scripts.
2. Start the API from `brusherp_api/BrushERP.API` with `dotnet run`.
3. Start the web app from `brusherp_web` with `npm install` and `npm start`.

For the initialized local development instance:

- API: `http://localhost:5195`
- Swagger: `http://localhost:5195/swagger`
- Web: `http://127.0.0.1:4200`
- Demo owner login: `owner` / `Owner@123`

Authentication uses JWT bearer tokens. Implemented areas include core masters, inventory, purchasing, manufacturing, packaging, sales through returns and credit notes, double-entry accounting vouchers, and party ledgers from persisted commercial transactions, and GST input/output reports.

The local SQL Server `BrushERP` database has been initialized with 46 tables, 3 views and 136 stored procedures. Development demo seed scripts have been executed locally. Persisted AppUser authentication is active; Development login remains available only as a fallback when it is explicitly configured.

## Current implementation status

Worker attendance and worker advance/salary/piece-wage payments now have persisted SQL tables and stored procedures, API endpoints, and an Angular workforce screen. Worker payments post balanced accounting vouchers using selectable wages-payable and cash/bank accounts. Dealer-specific product pricing and payment follow-up records are now persisted with validity/due dates and connected Angular screens.

POS billing is implemented as an atomic counter-sale transaction: it validates barcode and available finished goods, posts stock outward, creates an invoice with CGST/SGST or IGST, creates paid receipt allocations when paid now, and posts linked accounting vouchers. The dealer portal preview shows active dealer prices and creates pending sales orders.

A dedicated Quality Checkpoints screen is connected to persisted quality-inspection records. Users & Roles now support persisted AppUser records with roles and password hashes. Notifications are persisted with severity and Open/Done status and have a connected Angular alert inbox.

Backup & Audit now has persisted backup-manifest history, audit-log listing, JSON export and restore-structure validation. Consolidated reports and P&L/balance-sheet/cash-flow statement screens are connected to existing persisted transactions and chart-of-account vouchers.

Persisted CRUD is available for Company & Branch, Raw Material Master, Finished Product Master, Suppliers, Dealers & Customers, Workers, and Chart of Accounts. Inventory includes append-only raw-material and finished-goods movement ledgers, draft physical verification with posting, stock summaries, and barcode lookup. Purchasing requisitions support approval and conversion into draft purchase orders; orders support approval/cancellation; GRN enforces approved-order and quantity limits, records QC acceptance, and posts accepted quantity into raw-material stock. Purchase invoices are limited to accepted, unreturned, unbilled GRN quantities with decimal GST totals, and automatically post inventory/input-tax debits against supplier-payable credits; supplier payments and purchase returns/debit notes update stock and supplier balances; supplier payments also debit the selected payable liability and credit the selected cash/bank account through a linked balanced voucher. Manufacturing includes versioned BOM lines, production planning, stock readiness, atomic BOM issue, recorded material returns/wastage, production entries, QC totals, passed production inwards to finished goods, and rework outcomes, with job cards linked to production start and completion, and inspection checkpoint records with defect validation. Packaging configuration, packaging BOM, and packing entry are implemented; packing entries calculate box/carton counts and post packaging consumption to the raw-material ledger. Sales quotations and orders are implemented with acceptance/conversion, finished-goods stock checks, confirmation reservations, and cancellation release. Sales invoices support partial billing, state based CGST/SGST or IGST, GST totals, credit-limit validation, invoice balances, and linked receivable/revenue/output-tax vouchers. Customer receipts allocate to outstanding invoices, update paid/balance status, and create a source-linked balanced voucher debiting the selected cash/bank asset and crediting selected receivables in the same transaction. Delivery challans dispatch only invoiced quantities, release their order reservation, post finished-goods outward, and advance order status transactionally. Sales returns create GST-aware credit notes against dispatched challans, prevent duplicate or excess quantity credits, update receivables, and post good or damaged finished-goods movements atomically. Accounting vouchers enforce balanced debit and credit posting; party ledgers combine opening balances, invoices, receipts and payments, returns, and party-linked vouchers. Expenses are persisted with category, mode, date, amount, note, audit trail, and an automatic balanced voucher posted to the selected expense and cash/bank accounts. Trial balance is calculated from chart opening balances and posted accounting vouchers. P&L, balance sheet and cash-flow working reports are available, with accountant review required for final statutory presentation. Purchase invoice GST amounts are stored as a single total and therefore cannot be split into CGST/SGST/IGST by the report. SQL scripts have not been executed against a database.

