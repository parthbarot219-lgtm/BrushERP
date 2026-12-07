# BrushERP Role Access Report

## Result

Role-wise and module-wise access is implemented across the Angular UI and .NET API.

## Changed/new files

- `brusherp_web/src/app/core/services/permission.service.ts`
- `brusherp_web/src/app/core/security/permission.guard.ts`
- `brusherp_web/src/app/core/directives/has-permission.directive.ts`
- `brusherp_web/src/app/core/security/auth.guard.ts`
- `brusherp_web/src/app/core/http-interceptor/auth.interceptor.ts`
- `brusherp_web/src/app/core/components/admin-layout/admin-layout.ts/html`
- `brusherp_web/src/app/pages/dashboard/dashboard.ts/html`
- `brusherp_web/src/app/pages/core-master/core-master.ts/html`
- `brusherp_web/src/app/core/services/core-master.service.ts`
- `brusherp_api/BrushERP.API/Controllers/RolePermissionController.cs`
- `brusherp_api/BrushERP.API/Security/ModulePermissionAttribute.cs`
- `brusherp_api/BrushERP.API/Security/ModulePermissionFilter.cs`
- `brusherp_api/BrushERP.DataRepository/Repository/RolePermission/`
- `brusherp_api/BrushERP.DataAccess/Model/Common/RolePermissionModels.cs`
- `Database/Migrations/20261207_RoleAccessStep1.sql`
- `Database/StoredProcedures/AppUser.sql`
- `ROLE_PROGRESS.md`

## Database/API

- Additive tables: `RoleDefinition`, `RoleModulePermission`, `RolePreset`.
- Preset data is seeded but existing roles are not changed automatically.
- Existing roles start with full access for backward compatibility.
- Endpoints:
  - `GET /api/roles`
  - `POST /api/roles`
  - `PUT /api/roles`
  - `GET /api/roles/{id}/permissions`
  - `PUT /api/roles/{id}/permissions`
  - `GET /api/roles/presets`
  - `GET /api/auth/my-permissions`

## Module keys

`dashboard`, `company`, `raw-material-master`, `finished-product-master`, `suppliers`, `dealers-customers`, `workers`, `chart-of-accounts`, `raw-material-stock`, `physical-verification`, `finished-goods`, `barcodes`, `barcode-management`, `purchase-requisition`, `purchase`, `grn`, `purchase-invoice`, `purchase-return`, `supplier-payment`, `bom`, `production`, `job-cards`, `material-issue`, `production-entry`, `quality-control`, `quality-checkpoint`, `rework`, `packaging-configuration`, `packaging-bom`, `packing-entry`, `attendance`, `worker-payments`, `sales-quotation`, `sales-order`, `sales-invoice`, `pos`, `dispatch`, `delivery-challan`, `receipt`, `sales-return`, `dealer-price-list`, `payment-follow-up`, `dealer-portal`, `vouchers`, `ledger`, `trial-balance`, `cash-book`, `bank-book`, `financial-statements`, `gst`, `gst-maintenance`, `expenses`, `reports`, `users-roles`, `notifications`, `backup-audit`.

## Presets

Admin, Sales Team, Accounts Team, Store Manager, Purchase Team, Production Supervisor, and Worker.

Presets are applied only when an Admin chooses them; they are editable before saving.

## Migration

Run `Database/Migrations/20261207_RoleAccessStep1.sql` against SQL Server once.
Re-run `Database/StoredProcedures/AppUser.sql` if AppUser protection procedures are not applied through your existing migration process.

No existing user loses access on migration: role and module rows are seeded with full access.

## Validation

- .NET build: PASS, 0 warnings and 0 errors.
- Angular build: PASS; existing SCSS budget warning remains.
- Angular tests: 1 existing failure in `src/app/app.spec.ts` (`h1` title assertion).
- Route smoke checks: dashboard, users/roles, sales, POS, vouchers, reports, stock, production, dispatch, cash and bank routes all returned 200.
- Permission-call failure fallback: Dashboard-only.
- SQL/live API role restriction and 403 behavior requires SQL migration execution and a running API/database.

## Rollback

Revert feature commits as needed. SQL rollback for `RoleDefinition`, `RoleModulePermission`, `RolePreset` is intentionally not destructive and should be performed only by a database administrator after a pre-change backup.
