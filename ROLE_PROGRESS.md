# BrushERP Role Access Progress

## Step 0 - Find

- [x] Menu/sidebar: `brusherp_web/src/app/core/components/admin-layout/admin-layout.ts`
- [x] Sidebar template: `brusherp_web/src/app/core/components/admin-layout/admin-layout.html`
- [x] Routes: `brusherp_web/src/app/app.routes.ts`
- [x] Auth guard: `brusherp_web/src/app/core/security/auth.guard.ts`
- [x] Current user/role storage: `brusherp_web/src/app/core/security/auth.service.ts` (`brusherp-token`, `brusherp-user`)
- [x] JWT role claim: `brusherp_api/BrushERP.API/Controllers/AuthController.cs`
- [x] Users & Roles UI: `brusherp_web/src/app/pages/core-master/core-master.ts`, `brusherp_web/src/app/pages/core-master/core-master.html`
- [x] Core master service: `brusherp_web/src/app/core/services/core-master.service.ts`
- [x] Users/Roles API controller: `brusherp_api/BrushERP.API/Controllers/MasterDataController.cs`
- [x] Users/Roles repository: `brusherp_api/BrushERP.DataRepository/Repository/MasterData/MasterDataRepository.cs`
- [x] AppUser database table: `Database/Tables/AppUser.sql`
- [x] AppUser stored procedures: `Database/StoredProcedures/AppUser.sql`

## Real module/menu keys

- `dashboard`
- `company`
- `raw-material-master`
- `finished-product-master`
- `suppliers`
- `dealers-customers`
- `workers`
- `chart-of-accounts`
- `raw-material-stock`
- `physical-verification`
- `finished-goods`
- `barcodes`
- `barcode-management`
- `purchase-requisition`
- `purchase`
- `grn`
- `purchase-invoice`
- `purchase-return`
- `supplier-payment`
- `bom`
- `production`
- `job-cards`
- `material-issue`
- `production-entry`
- `quality-control`
- `quality-checkpoint`
- `rework`
- `packaging-configuration`
- `packaging-bom`
- `packing-entry`
- `attendance`
- `worker-payments`
- `sales-quotation`
- `sales-order`
- `sales-invoice`
- `pos`
- `dispatch`
- `delivery-challan`
- `receipt`
- `sales-return`
- `dealer-price-list`
- `payment-follow-up`
- `dealer-portal`
- `vouchers`
- `ledger`
- `trial-balance`
- `cash-book`
- `bank-book`
- `financial-statements`
- `gst`
- `gst-maintenance`
- `expenses`
- `reports`
- `users-roles`
- `notifications`
- `backup-audit`

## Next steps

- [x] Step 1 - role/module permission data model and server enforcement
  - Added role, role-permission and preset migration; existing roles seeded full-access
  - Added role/preset/permissions and my-permissions API endpoints
  - Added shared module permission authorization filter and controller module attributes
  - Admin/Owner always pass; last Admin protection added to AppUser update/delete procedures
  - Validation: .NET build PASS (0 warnings, 0 errors)
- [x] Step 2 - Angular permission service, menu, routes and 403 handling
  - Added permission service loading `/auth/my-permissions` with Dashboard-only fallback
  - Sidebar filters groups/items by module view permission
  - Auth guard filters direct routes and redirects blocked modules with a toast
  - Added `hasPermission` structural directive for Add/Edit/Delete/Print/Export buttons
  - Dashboard cards are permission-filtered
  - Global HTTP interceptor reports API 403 responses without logout
  - Validation: .NET build PASS (0 warnings, 0 errors)
  - Validation: Angular build PASS (existing SCSS budget warning)
  - Validation: Angular tests unchanged: 1 existing `app.spec.ts` title failure
- [ ] Step 3 - Roles matrix/presets in Users & Roles
- [ ] Step 4 - final build, smoke checks and report
