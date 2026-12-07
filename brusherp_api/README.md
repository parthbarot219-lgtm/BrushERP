# BrushERP API

.NET 8 Web API using Dapper and `Microsoft.Data.SqlClient`. The API calls SQL Server stored procedures and does not create or migrate a database.

Configure `ConnectionStrings:DefaultConnection`, `Authentication:SecretKey`, and development login credentials through user secrets or environment variables. Login is available only under the Development environment. API master endpoints require a JWT bearer token.

The API includes master data, raw-material inventory, purchasing, manufacturing, packaging, sales, finance, GST, workforce, notifications, backup/audit and financial-statements operations. Authentication accepts active persisted AppUser records and retains a Development-only configured fallback login. See the workspace root README and `../Database/README.md` for setup.

