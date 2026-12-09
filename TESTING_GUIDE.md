# BrushERP Testing Guide

આ guide QA tester માટે છે. App screens, forms, buttons અને reports પરથી testing કરો. Database tables અથવા SQL queries test કરો નહીં.

## A. PROJECT OVERVIEW

BrushERP Siddhi Swastik Brush માટે Angular ERP application છે. Manufacturing, inventory, purchasing, sales અને accountsનું work manage કરે છે.

- Tech stack: Angular 22 standalone web app, .NET 8 Web API, Dapper, Microsoft SQL Server.
- Web: `brusherp_web`
- API: `brusherp_api/BrushERP.API`
- Start web: `cd brusherp_web`; `npm install`; `npm start`
- Start API: `cd brusherp_api/BrushERP.API`; `dotnet run`
- Local Web URL: `http://127.0.0.1:4200`
- Local API URL: `http://localhost:5195`
- Credentials: demo owner `owner` / `Owner@123` અથવા project-configured Development credentials.
- **ધારણા (ASSUMPTION):** API અને SQL Server tayari હોય તો જ live testing શક્ય છે.

## B. TEST SETUP

### Roles

- Owner/Admin
- Sales Team
- Accounts Team
- Store Manager
- Purchase Team
- Production Supervisor
- Worker
- Custom role: preset change પછી permission matrix verify કરવા માટે.

### Test data

- 1 company/branch; 2 branch name variants
- 3 raw materials: normal, low-stock અને zero-stock
- 3 finished products: one in-stock, one low-stock અને one GST product
- 2 suppliers; 2 dealers/customers: paid અને outstanding
- 2 workers
- 1 chart account set for Cash/Bank, payable અને receivable
- GST-enabled અને GST-disabled sample transactions
- Small BOM: finished product → raw materials

### Backup steps

1. Testing start પહેલાં approved SQL Server backup લઈ.
2. Backup location અને restore owner sign-off લખો.
3. Demo/reset actions execute નથી કરતા.
4. Testing শেষে created test recordsની list Bug Logમાં મૂકો.
5. Testing real data પર નથી કરતી; dedicated test database preferred છે.

## C. MODULE GUIDE AND TESTS

### M1: Login

- Purpose: user identity અને role-based session open કરે છે.
- Who uses it: બધા roles.
- Impact: Dashboard અને menu visibility affect કરે; Logout session close કરે.
- Preconditions: active user credentials અને API running.

1. Action -> valid Username અને Password `Sign in`. -> Dashboard open થાય. -> Impact check: sidebar role-valid modules દેખાય. [ ] Pass [ ] Fail
2. Action -> wrong Password. -> sign-in error દેખાય. -> Impact check: Dashboard open ન થાય. [ ] Pass [ ] Fail
3. Action -> empty Username/Password. -> Sign in disabled અથવા validation error. -> Impact check: session open ન થાય. [ ] Pass [ ] Fail
4. Negative -> inactive user login. -> login reject અથવા clear error. -> Impact check: protected pages open ન થાય. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M2: Dashboard

- Purpose: sales, stock, purchase, production, outstanding અને profit snapshot આપે.
- Who uses it: permitted Owner/Admin અને departments.
- Impact: પરસ્પર transaction modulesના live totals reflect કરે.
- Preconditions: at least sales, purchase, stock અને expense data.

1. Action -> permitted login પછી Dashboard open. -> role-valid KPI cards દેખાય. -> Impact check: menu and cards permission match. [ ] Pass [ ] Fail
2. Action -> new posted transaction create પછી Dashboard open. -> relevant total update. -> Impact check: corresponding module data open કરી compare. [ ] Pass [ ] Fail
3. Action -> `raw-material`, `finished-goods` data compare. -> low-stock alert count clear. -> Impact check: stock pages open. [ ] Pass [ ] Fail
4. Negative -> role cards permission revoke. -> revoked KPI/cards hide થાય. -> Impact check: direct URL blocked. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M3: Logout

- Purpose: active session terminate કરે.
- Who uses it: બધા logged-in users.
- Impact: પછીના protected pages access અટકાવે.
- Preconditions: user logged in.

1. Action -> topbar `Sign out` click. -> Login page open. -> Impact check: direct dashboard URL login તરફ redirect. [ ] Pass [ ] Fail
2. Action -> Logout પછી browser back. -> stale protected page open ન થાય. -> Impact check: session prompt. [ ] Pass [ ] Fail
3. Negative -> no permission user Logout. -> safe session end. -> Impact check: Login page remains usable. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M4: Company & Branch

- Purpose: company/branch master data define કરે.
- Who uses it: Owner/Admin.
- Impact: transactions અને reports location context supply કરે.
- Preconditions: Admin login.

1. Action -> `Add record`, valid company/branch details fill, `Save record`. -> row listમાં દેખાય. -> Impact check: invoice/branch option update. [ ] Pass [ ] Fail
2. Action -> existing row edit. -> updated name/status listમાં. -> Impact check: dependent forms latest value display. [ ] Pass [ ] Fail
3. Action -> inactive/duplicate value test. -> system validate or clear error. -> Impact check: no invalid branch in transaction. [ ] Pass [ ] Fail
4. Negative -> required field blank અને Archive. -> save/archive validation. -> Impact check: record not removed unexpectedly. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M5: Raw Material Master

- Purpose: raw material code, name, unit અને stock settings manage કરે.
- Who uses it: Store Manager/Admin.
- Impact: stock, purchase, BOM અને material issue feed કરે.
- Preconditions: unit/account convention ready.

1. Action -> `Add raw material`, valid fields fill, `Save material`. -> listમાં new material. -> Impact check: Raw Material Stock dropdown update. [ ] Pass [ ] Fail
2. Action -> edit name/minimum stock/status. -> latest details list અને stock page. -> Impact check: low-stock value update. [ ] Pass [ ] Fail
3. Action -> Archive. -> material inactive. -> Impact check: new transaction dropdown behavior verify. [ ] Pass [ ] Fail
4. Negative -> blank name/code અથવા duplicate code. -> validation/error. -> Impact check: duplicate/raw invalid entry absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M6: Finished Product Master

- Purpose: finished brush/product data, image URL અને stock settings manage.
- Who uses it: Store Manager/Production/Admin.
- Impact: BOM, production, packaging અને sales dropdown feed.
- Preconditions: unit and GST details ready.

1. Action -> `Add record`, product details save. -> product list update. -> Impact check: Sales and Finished Goods open. [ ] Pass [ ] Fail
2. Action -> edit name/status/minimum stock. -> updated product display. -> Impact check: price/order/stock pages latest. [ ] Pass [ ] Fail
3. Action -> invalid image URL input. -> URL field clear validation અથવા safe display. -> Impact check: app crash ન થાય. [ ] Pass [ ] Fail
4. Negative -> duplicate product/blank required fields. -> save blocked. -> Impact check: duplicate record absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M7: Suppliers

- Purpose: supplier party and opening information manage.
- Who uses it: Purchase Team/Admin.
- Impact: purchase requisition, GRN, invoice અને supplier payment.
- Preconditions: supplier legal/basic data available.

1. Action -> add valid supplier and save. -> supplier list update. -> Impact check: Purchase Orders dropdown. [ ] Pass [ ] Fail
2. Action -> edit supplier details. -> updated party name appears. -> Impact check: purchase/invoice/payment pages. [ ] Pass [ ] Fail
3. Action -> Archive supplier. -> inactive status. -> Impact check: new transactions exclude/flag. [ ] Pass [ ] Fail
4. Negative -> duplicate/blank party fields. -> validation/error. -> Impact check: invalid supplier absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M8: Dealers & Customers

- Purpose: dealer/customer parties, credit અને category manage.
- Who uses it: Sales/Accounts/Admin.
- Impact: quotations, invoices, POS, returns અને receipts.
- Preconditions: opening balance/category agreed.

1. Action -> add dealer/customer અને save. -> master list update. -> Impact check: Sales Invoice dropdown. [ ] Pass [ ] Fail
2. Action -> edit credit limit/category. -> latest values reflect. -> Impact check: invoice/price check. [ ] Pass [ ] Fail
3. Action -> Archive. -> party inactive. -> Impact check: new sales entry handles safely. [ ] Pass [ ] Fail
4. Negative -> invalid credit limit/duplicate name. -> validation/error. -> Impact check: invalid party absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M9: Workers

- Purpose: worker master અને payroll identity manage.
- Who uses it: Production/Accounts/Admin.
- Impact: attendance, payments અને payroll summary.
- Preconditions: worker details ready.

1. Action -> add worker and save. -> Worker list update. -> Impact check: Attendance dropdown. [ ] Pass [ ] Fail
2. Action -> edit worker wage/status. -> updated details. -> Impact check: payment/payroll latest. [ ] Pass [ ] Fail
3. Action -> Archive worker. -> inactive. -> Impact check: future attendance rejects/inactive. [ ] Pass [ ] Fail
4. Negative -> duplicate/blank required fields. -> validation/error. -> Impact check: invalid worker absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M10: Chart of Accounts

- Purpose: accounting accounts/categories define.
- Who uses it: Accounts/Admin.
- Impact: vouchers, expenses, cash/bank અને statements.
- Preconditions: account names/groups prepared.

1. Action -> add cash/bank/expense/payable/receivable account. -> account list update. -> Impact check: voucher/expense dropdown. [ ] Pass [ ] Fail
2. Action -> edit account name/group/status. -> latest account display. -> Impact check: reports reflect. [ ] Pass [ ] Fail
3. Action -> Archive unused account. -> inactive. -> Impact check: new voucher avoids inactive account. [ ] Pass [ ] Fail
4. Negative -> duplicate/blank account. -> save blocked. -> Impact check: invalid duplicate absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M11: Users & Roles

- Purpose: AppUser અને role/module/action permissions manage.
- Who uses it: Owner/Admin.
- Impact: menu, direct routes અને API actions control.
- Preconditions: Admin login and one test role.

1. Action -> Users tab: add active user with role. -> user list update. -> Impact check: logout/login with new role. [ ] Pass [ ] Fail
2. Action -> Roles tab create role, apply preset/edit matrix, `Save permissions`. -> role permissions persist. -> Impact check: reload/menu/direct URL. [ ] Pass [ ] Fail
3. Action -> revoke View/Edit/Delete. -> buttons/routes/403 enforce. -> Impact check: affected module. [ ] Pass [ ] Fail
4. Negative -> remove last Admin or invalid password/duplicate username. -> protection/error. -> Impact check: at least one Admin remains. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M12: Raw Material Stock

- Purpose: raw stock summary અને append-only movement history.
- Who uses it: Store Manager/Admin.
- Impact: purchase GRN, issue, rework અને dashboard low-stock.
- Preconditions: raw material master ready.

1. Action -> valid raw movement `Post movement`. -> summary/history update. -> Impact check: GRN/issue stock options. [ ] Pass [ ] Fail
2. Action -> negative/zero quantity entry. -> validation or clear error. -> Impact check: stock unchanged. [ ] Pass [ ] Fail
3. Action -> movement history open. -> posted movement direction and balance clear. -> Impact check: Dashboard low-stock. [ ] Pass [ ] Fail
4. Negative -> duplicate/reverse overavailable qty. -> blocked/error. -> Impact check: no negative stock. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M13: Physical Verification

- Purpose: stockcount draft and posting reconcile inventory.
- Who uses it: Store Manager/Admin.
- Impact: Raw/Finished stock summary adjust.
- Preconditions: stock exists and verifier ready.

1. Action -> `New verification`, enter counted quantity, `Save draft`. -> draft record. -> Impact check: stock unchanged before post. [ ] Pass [ ] Fail
2. Action -> post verification. -> posted record and stock adjustment. -> Impact check: Stock page and history. [ ] Pass [ ] Fail
3. Action -> edit/count mismatch. -> system records variance. -> Impact check: reports show mismatch. [ ] Pass [ ] Fail
4. Negative -> blank counted quantity/over-post. -> validation/error. -> Impact check: no duplicate stock adjustment. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M14: Finished Goods

- Purpose: finished-goods stock અને movement monitor.
- Who uses it: Store/Production/Sales.
- Impact: sales stock check, invoice, dispatch અને dashboard.
- Preconditions: product master and production/packing stock.

1. Action -> open Finished Goods. -> stock and movement list correct. -> Impact check: POS/Sales stock. [ ] Pass [ ] Fail
2. Action -> post valid finished movement. -> summary/history update. -> Impact check: sales availability. [ ] Pass [ ] Fail
3. Action -> movement attempt for unavailable qty. -> blocked/error. -> Impact check: stock unchanged. [ ] Pass [ ] Fail
4. Negative -> invalid product/quantity. -> validation/error. -> Impact check: no movement. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M15: Barcodes

- Purpose: barcode lookup અને scan log.
- Who uses it: Store/POS/Sales.
- Impact: barcode registration અને POS lookup.
- Preconditions: barcode records exist.

1. Action -> valid barcode lookup. -> matching product/material. -> Impact check: POS accepts barcode. [ ] Pass [ ] Fail
2. Action -> repeated successful lookup. -> scan log update. -> Impact check: Barcode Management scan log. [ ] Pass [ ] Fail
3. Action -> unknown barcode. -> clear not-found message. -> Impact check: no transaction item. [ ] Pass [ ] Fail
4. Negative -> blank barcode/special text. -> validation/error. -> Impact check: no false match. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M16: Barcode Management

- Purpose: barcode register અને print-label management.
- Who uses it: Store/Admin.
- Impact: Barcode Lookup/POS scan.
- Preconditions: product exists.

1. Action -> `Add barcode`, select product, save. -> barcode register row. -> Impact check: Barcode Lookup find. [ ] Pass [ ] Fail
2. Action -> print/label action. -> printable label opens. -> Impact check: printed code matches record. [ ] Pass [ ] Fail
3. Action -> duplicate barcode assign. -> duplicate warning/block. -> Impact check: existing mapping unchanged. [ ] Pass [ ] Fail
4. Negative -> blank barcode/inactive product. -> validation/error. -> Impact check: invalid register row absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M17: Purchase Requisition

- Purpose: purchase demand request create/approve.
- Who uses it: Purchase/Store/Approver.
- Impact: approved requisition converts to Purchase Order.
- Preconditions: supplier/raw material master ready.

1. Action -> create requisition. -> Draft list. -> Impact check: Purchase Orders conversion option. [ ] Pass [ ] Fail
2. Action -> approve requisition. -> Approved status. -> Impact check: convert creates draft order. [ ] Pass [ ] Fail
3. Action -> cancel/change invalid quantity. -> status/reject. -> Impact check: no excess order quantity. [ ] Pass [ ] Fail
4. Negative -> zero/negative quantity. -> validation/error. -> Impact check: requisition absent. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M18: Purchase Orders

- Purpose: supplier purchase quantity અને terms manage.
- Who uses it: Purchase Team/Admin.
- Impact: GRN and supplier purchasing.
- Preconditions: approved requisition or direct draft.

1. Action -> create/approve purchase order. -> approved status. -> Impact check: GRN available. [ ] Pass [ ] Fail
2. Action -> cancel order. -> cancelled status. -> Impact check: GRN blocked. [ ] Pass [ ] Fail
3. Action -> order edit before receiving. -> latest quantity/party. -> Impact check: GRN limit update. [ ] Pass [ ] Fail
4. Negative -> exceed/cancel order quantity. -> validation/error. -> Impact check: no over-quantity GRN. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M19: GRN & Quality Check

- Purpose: goods receipt and accepted/rejected quantity record.
- Who uses it: Store/QC/Purchase.
- Impact: raw stock, purchase invoice અને QC.
- Preconditions: approved order and received goods.

1. Action -> post GRN accepted qty. -> GRN record; stock inward. -> Impact check: Raw Stock and Invoice. [ ] Pass [ ] Fail
2. Action -> QC accepted/rejected split. -> quantities clear. -> Impact check: only accepted stock/invoice. [ ] Pass [ ] Fail
3. Action -> duplicate/over-limit GRN. -> blocked/error. -> Impact check: stock unchanged. [ ] Pass [ ] Fail
4. Negative -> blank accepted qty/invalid QC. -> validation/error. -> Impact check: no GRN. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M20: Purchase Invoices

- Purpose: supplier invoice, GST અને payable record.
- Who uses it: Accounts/Purchase.
- Impact: supplier balance, stock and accounting.
- Preconditions: accepted unbilled GRN.

1. Action -> create invoice from accepted GRN. -> invoice and balance. -> Impact check: Supplier outstanding/ledger. [ ] Pass [ ] Fail
2. Action -> edit invoice non-posted fields. -> updated totals. -> Impact check: reports/latest GST. [ ] Pass [ ] Fail
3. Action -> exceed accepted/unbilled quantity. -> blocked. -> Impact check: no duplicate payable. [ ] Pass [ ] Fail
4. Negative -> blank amount/wrong GST. -> validation/error. -> Impact check: no invoice. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M21: Purchase Returns

- Purpose: returned purchase quantity અને debit note.
- Who uses it: Purchase/Accounts.
- Impact: stock, supplier balance અને vouchers.
- Preconditions: posted purchase invoice/GRN.

1. Action -> valid purchase return/post. -> debit note and stock outward. -> Impact check: supplier balance. [ ] Pass [ ] Fail
2. Action -> duplicate/excess return. -> blocked. -> Impact check: stock unchanged. [ ] Pass [ ] Fail
3. Action -> partial return. -> remaining balance correct. -> Impact check: invoice/ledger. [ ] Pass [ ] Fail
4. Negative -> blank quantity/invalid invoice. -> validation/error. -> Impact check: no debit. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M22: Supplier Payments

- Purpose: supplier payable clear with cash/bank.
- Who uses it: Accounts/Admin.
- Impact: supplier ledger, cash/bank અને vouchers.
- Preconditions: supplier invoice outstanding.

1. Action -> record valid supplier payment. -> payment list and balance update. -> Impact check: supplier ledger/cash bank. [ ] Pass [ ] Fail
2. Action -> amount partial payment. -> remaining payable correct. -> Impact check: invoices. [ ] Pass [ ] Fail
3. Action -> overpayment. -> block or clear error. -> Impact check: no negative balance. [ ] Pass [ ] Fail
4. Negative -> blank account/amount. -> validation/error. -> Impact check: no voucher. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M23: Bill of Materials

- Purpose: versioned finished product raw-material recipe.
- Who uses it: Production/Engineering.
- Impact: production readiness, material issue અને costing.
- Preconditions: finished product અને raw materials.

1. Action -> add BOM line, quantities save. -> BOM list. -> Impact check: Production Order list. [ ] Pass [ ] Fail
2. Action -> edit/replace BOM line. -> new version/latest line. -> Impact check: material issue. [ ] Pass [ ] Fail
3. Action -> invalid duplicate/wrong qty. -> validation/error. -> Impact check: no invalid issue. [ ] Pass [ ] Fail
4. Negative -> negative qty/zero BOM. -> save blocked. -> Impact check: production not start. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M24: Production Orders

- Purpose: production plan, status અને stock readiness.
- Who uses it: Production Supervisor/Admin.
- Impact: job cards, material issue, production entry.
- Preconditions: finished product and BOM.

1. Action -> create and approve production order. -> status and job card. -> Impact check: Job Cards. [ ] Pass [ ] Fail
2. Action -> check stock readiness. -> ready/material pending clear. -> Impact check: Material Issue. [ ] Pass [ ] Fail
3. Action -> cancel before start. -> cancelled status. -> Impact check: no stock issue. [ ] Pass [ ] Fail
4. Negative -> no BOM/negative quantity. -> validation/error. -> Impact check: no production. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M25: Job Cards

- Purpose: production work execution card અને print.
- Who uses it: Production Supervisor/Worker.
- Impact: Production Order status మరియు QC.
- Preconditions: production order exists.

1. Action -> open Job Cards. -> linked card visible. -> Impact check: Production page status. [ ] Pass [ ] Fail
2. Action -> print list. -> printed card/list opens. -> Impact check: printed fields match. [ ] Pass [ ] Fail
3. Action -> filter/search job card. -> matching result. -> Impact check: no unrelated card. [ ] Pass [ ] Fail
4. Negative -> no records/nonexistent card. -> empty state/clear result. -> Impact check: app remains stable. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M26: Material Issue

- Purpose: raw material issue/return/wastage against production.
- Who uses it: Store/Production.
- Impact: raw stock, production readiness અને movement history.
- Preconditions: production order and BOM stock.

1. Action -> valid issue. -> stock outward and issue record. -> Impact check: Raw Stock/Production. [ ] Pass [ ] Fail
2. Action -> return/wastage quantity. -> movement status correct. -> Impact check: available stock. [ ] Pass [ ] Fail
3. Action -> issue beyond BOM/available. -> blocked. -> Impact check: no negative stock. [ ] Pass [ ] Fail
4. Negative -> blank product/quantity. -> validation/error. -> Impact check: no movement. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M27: Production Entry

- Purpose: completed production quantity record.
- Who uses it: Production.
- Impact: finished goods, job card અને Production Order.
- Preconditions: production order/material issue.

1. Action -> enter passed quantity. -> production entry and finished stock inward. -> Impact check: Finished Goods. [ ] Pass [ ] Fail
2. Action -> enter rework quantity. -> rework status. -> Impact check: Rework page. [ ] Pass [ ] Fail
3. Action -> over-production. -> validation/error if applicable. -> Impact check: stock no excess. [ ] Pass [ ] Fail
4. Negative -> negative/blank quantity. -> save blocked. -> Impact check: no stock change. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M28: Quality Control

- Purpose: production QC record and totals.
- Who uses it: QC/Production.
- Impact: passed/rejected/rework production quantities.
- Preconditions: production entry exists.

1. Action -> record QC passed qty. -> QC totals update. -> Impact check: Finished Goods. [ ] Pass [ ] Fail
2. Action -> record defect qty. -> rejected/rework split. -> Impact check: Rework/defect report. [ ] Pass [ ] Fail
3. Action -> totals mismatch entry qty. -> validation/error. -> Impact check: no stock posting. [ ] Pass [ ] Fail
4. Negative -> blank reason/negative qty. -> save blocked. -> Impact check: no false QC. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M29: Quality Checkpoints

- Purpose: dedicated inspection checkpoints persist.
- Who uses it: QC/Admin.
- Impact: GRN/production QC evidence.
- Preconditions: inspected item exists.

1. Action -> create checkpoint with result. -> record list. -> Impact check: GRN/Production linked screen. [ ] Pass [ ] Fail
2. Action -> edit unresolved checkpoint. -> updated result. -> Impact check: linked quality status. [ ] Pass [ ] Fail
3. Action -> duplicate checkpoint. -> warning/block if enforced. -> Impact check: no duplicate result. [ ] Pass [ ] Fail
4. Negative -> blank defect/result/invalid qty. -> validation/error. -> Impact check: no record. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M30: Rework

- Purpose: defective production outcome track.
- Who uses it: Production/QC.
- Impact: finished goods and stock movement.
- Preconditions: rejected/rework quantity.

1. Action -> post valid rework. -> rework record/status. -> Impact check: Production/Finished Goods. [ ] Pass [ ] Fail
2. Action -> complete rework successfully. -> passed quantity moves/records. -> Impact check: stock. [ ] Pass [ ] Fail
3. Action -> rework more than rejected. -> blocked/error. -> Impact check: stock unchanged. [ ] Pass [ ] Fail
4. Negative -> blank outcome/negative qty. -> validation/error. -> Impact check: no false completion. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M31: Packaging Configuration

- Purpose: packaging setup define.
- Who uses it: Packaging/Production/Admin.
- Impact: Packaging BOM અને Packing Entry.
- Preconditions: packaging products/configs prepared.

1. Action -> create valid packaging configuration. -> configuration list. -> Impact check: BOM dropdown. [ ] Pass [ ] Fail
2. Action -> edit configuration. -> latest setup. -> Impact check: packing calculation. [ ] Pass [ ] Fail
3. Action -> Archive unused. -> inactive. -> Impact check: new packing entry. [ ] Pass [ ] Fail
4. Negative -> duplicate/blank config. -> validation/error. -> Impact check: no invalid entry. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M32: Packaging BOM

- Purpose: finished product packaging components.
- Who uses it: Packaging/Production.
- Impact: packing consumption અને raw stock.
- Preconditions: packaging config and raw materials.

1. Action -> add packaging BOM line. -> BOM list. -> Impact check: Packing Entry. [ ] Pass [ ] Fail
2. Action -> edit qty/material. -> latest consumption. -> Impact check: packing post. [ ] Pass [ ] Fail
3. Action -> duplicate line. -> warning/block. -> Impact check: no double consumption. [ ] Pass [ ] Fail
4. Negative -> zero/negative qty. -> validation/error. -> Impact check: no movement. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M33: Packing Entry

- Purpose: boxes/cartons packing અને material consumption.
- Who uses it: Packaging/Store.
- Impact: finished goods અને raw material stock.
- Preconditions: Packaging BOM and finished goods.

1. Action -> post valid packing. -> box/carton totals. -> Impact check: raw stock decreases. [ ] Pass [ ] Fail
2. Action -> partial packing. -> remaining quantity correct. -> Impact check: Finished Goods. [ ] Pass [ ] Fail
3. Action -> packing beyond available material. -> blocked. -> Impact check: no negative stock. [ ] Pass [ ] Fail
4. Negative -> blank config/qty. -> validation/error. -> Impact check: no post. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M34: Attendance

- Purpose: worker daily attendance record.
- Who uses it: Workforce/Production/Admin.
- Impact: payroll summary અને worker payments.
- Preconditions: workers exist.

1. Action -> Add attendance valid worker/date. -> attendance record. -> Impact check: Payroll Summary. [ ] Pass [ ] Fail
2. Action -> change status/hour. -> updated summary. -> Impact check: worker payment. [ ] Pass [ ] Fail
3. Action -> duplicate same worker/date. -> warning/block. -> Impact check: one attendance count. [ ] Pass [ ] Fail
4. Negative -> missing worker/date/invalid hours. -> validation/error. -> Impact check: no record. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M35: Worker Payments

- Purpose: salary/advance/piece-wage payment record.
- Who uses it: Accounts/Workforce.
- Impact: Payroll Summary, cash/bank અને vouchers.
- Preconditions: worker/master cash/bank account.

1. Action -> Record payment valid worker/account/amount. -> payment list/balance. -> Impact check: payroll/voucher/cash. [ ] Pass [ ] Fail
2. Action -> change payment type. -> correct label/type. -> Impact check: summary. [ ] Pass [ ] Fail
3. Action -> over/duplicate amount. -> clear validation/warning. -> Impact check: no duplicate voucher. [ ] Pass [ ] Fail
4. Negative -> blank account/worker/amount. -> save blocked. -> Impact check: no accounting post. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M36: Sales Quotations

- Purpose: customer quotation before order.
- Who uses it: Sales Team.
- Impact: Sales Orders conversion.
- Preconditions: customer/product/price ready.

1. Action -> create quotation, save. -> quotation list. -> Impact check: Sales Orders convert option. [ ] Pass [ ] Fail
2. Action -> edit quantity/rate. -> latest totals. -> Impact check: converted order. [ ] Pass [ ] Fail
3. Action -> convert accepted quotation. -> pending order. -> Impact check: Sales Orders. [ ] Pass [ ] Fail
4. Negative -> blank customer/qty/duplicate conversion. -> validation/error. -> Impact check: no extra order. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M37: Sales Orders

- Purpose: confirmed customer order and stock reservation.
- Who uses it: Sales Team.
- Impact: invoice, dispatch અને finished-goods availability.
- Preconditions: accepted quotation or direct order.

1. Action -> create/confirm order. -> order status/reservation. -> Impact check: invoice/stock availability. [ ] Pass [ ] Fail
2. Action -> cancel unfulfilled order. -> cancellation releases reservation. -> Impact check: Finished Goods. [ ] Pass [ ] Fail
3. Action -> exceed available stock. -> stock check/block. -> Impact check: no negative stock. [ ] Pass [ ] Fail
4. Negative -> blank party/product/qty. -> validation/error. -> Impact check: no reservation. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M38: Sales Invoices

- Purpose: GST invoice, credit limit અને receivable.
- Who uses it: Sales/Accounts.
- Impact: receipt, ledger, dispatch, GST અને reports.
- Preconditions: customer/product/available stock.

1. Action -> create valid invoice. -> invoice, GST and balance. -> Impact check: Receipts/Party Ledger. [ ] Pass [ ] Fail
2. Action -> partial invoice against order. -> billed/balance quantity. -> Impact check: remaining order. [ ] Pass [ ] Fail
3. Action -> credit limit or over-billed qty. -> block/error. -> Impact check: no extra receivable. [ ] Pass [ ] Fail
4. Negative -> blank GST/rate/qty or invalid customer. -> validation/error. -> Impact check: no invoice. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M39: POS Billing

- Purpose: atomic counter sale through barcode/payment.
- Who uses it: Sales/POS operator.
- Impact: finished stock, invoice, receipt અને voucher.
- Preconditions: barcode/stock, customer cash option.

1. Action -> scan/add valid barcode and Pay now. -> invoice/receipt/stock outward. -> Impact check: Sales, stock, ledger. [ ] Pass [ ] Fail
2. Action -> Pay later. -> invoice balance outstanding. -> Impact check: Receipts/Payment Follow-up. [ ] Pass [ ] Fail
3. Action -> unknown barcode/unavailable stock. -> block/error. -> Impact check: no partial sale. [ ] Pass [ ] Fail
4. Negative -> zero qty/invalid payment amount. -> validation/error. -> Impact check: no invoice/receipt. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M40: Delivery & Dispatch

- Purpose: invoice-based delivery challan અને finished stock outward.
- Who uses it: Dispatch/Sales/Store.
- Impact: invoice order status અને sales return eligibility.
- Preconditions: posted invoice and available dispatch qty.

1. Action -> create challan for invoiced quantity. -> dispatch record and stock outward. -> Impact check: Sales Invoice/stock. [ ] Pass [ ] Fail
2. Action -> partial dispatch. -> remaining qty and status. -> Impact check: invoice/order. [ ] Pass [ ] Fail
3. Action -> dispatch above invoiced qty. -> block/error. -> Impact check: no stock excess. [ ] Pass [ ] Fail
4. Negative -> blank invoice/qty. -> validation/error. -> Impact check: no challan. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M41: Receipts

- Purpose: customer payment allocate to invoices.
- Who uses it: Accounts/Sales.
- Impact: invoice paid/balance, receivable અને cash/bank.
- Preconditions: outstanding invoice and cash/bank account.

1. Action -> add receipt, allocate valid amount. -> receipt and invoice balance update. -> Impact check: ledger/cash bank. [ ] Pass [ ] Fail
2. Action -> over/partial allocation. -> status Paid/Partial correct. -> Impact check: follow-up list. [ ] Pass [ ] Fail
3. Action -> overpay invoice. -> block/error. -> Impact check: balance not negative. [ ] Pass [ ] Fail
4. Negative -> blank account/customer/amount. -> validation/error. -> Impact check: no voucher. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M42: Sales Returns

- Purpose: dispatched sale credit note અને stock reversal.
- Who uses it: Sales/Accounts/Store.
- Impact: invoice balance, receivable, finished stock અને GST.
- Preconditions: dispatched challan returnable.

1. Action -> create good/damaged return. -> credit note and stock update. -> Impact check: invoice/ledger/stock. [ ] Pass [ ] Fail
2. Action -> duplicate/excess return. -> block/error. -> Impact check: no duplicate credit. [ ] Pass [ ] Fail
3. Action -> partial return. -> remaining returnable qty. -> Impact check: challan/invoice. [ ] Pass [ ] Fail
4. Negative -> blank qty/challan/reason. -> validation/error. -> Impact check: no credit. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M43: Dealer Price List

- Purpose: dealer/category/specific product price validity.
- Who uses it: Sales/Admin.
- Impact: Sales/POS effective price.
- Preconditions: dealer and finished product exist.

1. Action -> add valid effective date/rate/save. -> price list row. -> Impact check: POS/Sales resolved price. [ ] Pass [ ] Fail
2. Action -> edit rate/date. -> latest effective price. -> Impact check: future/new invoices. [ ] Pass [ ] Fail
3. Action -> expired/duplicate overlapping record. -> clear validity behavior. -> Impact check: standard price fallback. [ ] Pass [ ] Fail
4. Negative -> blank dealer/product/rate. -> validation/error. -> Impact check: no price record. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M44: Payment Follow-up

- Purpose: due customer reminder tracking.
- Who uses it: Sales/Accounts.
- Impact: outstanding receipts અને notification follow-up.
- Preconditions: customer outstanding invoice.

1. Action -> add due date/remark. -> follow-up list. -> Impact check: customer outstanding. [ ] Pass [ ] Fail
2. Action -> edit status/follow-up date. -> latest status. -> Impact check: notification/list. [ ] Pass [ ] Fail
3. Action -> paid invoice follow-up. -> closed/obsolete state clear. -> Impact check: no active due reminder. [ ] Pass [ ] Fail
4. Negative -> blank customer/date/invalid status. -> validation/error. -> Impact check: no follow-up. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M45: Dealer Portal

- Purpose: dealer order preview and pending sales order.
- Who uses it: Dealer/preview role.
- Impact: sales order/pricing.
- Preconditions: active dealer prices and products.

1. Action -> open portal, select dealer/product. -> active price preview. -> Impact check: dealer price list. [ ] Pass [ ] Fail
2. Action -> submit valid pending order. -> pending sales order. -> Impact check: Sales Orders. [ ] Pass [ ] Fail
3. Action -> invalid/zero quantity. -> validation/error. -> Impact check: no order. [ ] Pass [ ] Fail
4. Negative -> inactive dealer/expired price. -> blocked/standard fallback clear. -> Impact check: no wrong price. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M46: Vouchers & Ledgers

- Purpose: balanced vouchers and combined party ledgers.
- Who uses it: Accounts/Admin.
- Impact: Trial Balance, cash/bank, GST અને statements.
- Preconditions: Chart of Accounts and transactions.

1. Action -> create balanced voucher debit/credit. -> voucher saved. -> Impact check: ledger/trial balance. [ ] Pass [ ] Fail
2. Action -> reverse voucher. -> opposite linked voucher. -> Impact check: original reversal link. [ ] Pass [ ] Fail
3. Action -> unbalanced or duplicate line. -> block/error. -> Impact check: no false posting. [ ] Pass [ ] Fail
4. Negative -> blank account/amount/date. -> validation/error. -> Impact check: no voucher. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M47: Trial Balance

- Purpose: debit/credit account totals report.
- Who uses it: Accounts/Admin.
- Impact: vouchers and financial statements.
- Preconditions: posted vouchers.

1. Action -> open Trial Balance/date range. -> totals display. -> Impact check: vouchers included. [ ] Pass [ ] Fail
2. Action -> compare debit/credit total. -> totals balance. -> Impact check: Ledger. [ ] Pass [ ] Fail
3. Action -> invalid date range. -> validation/empty result. -> Impact check: no wrong period. [ ] Pass [ ] Fail
4. Negative -> no data. -> empty/zero state. -> Impact check: app stable. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M48: Cash Book

- Purpose: cash account movement report.
- Who uses it: Accounts.
- Impact: vouchers and financial statements.
- Preconditions: cash transactions.

1. Action -> open Cash Book. -> cash movements. -> Impact check: receipt/payment/expense. [ ] Pass [ ] Fail
2. Action -> filter date/account. -> matching cash lines. -> Impact check: Dashboard. [ ] Pass [ ] Fail
3. Action -> print/export if available. -> correct current view. -> Impact check: opening/closing values. [ ] Pass [ ] Fail
4. Negative -> invalid date range. -> validation/empty. -> Impact check: no wrong data. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M49: Bank Book

- Purpose: bank account movement report.
- Who uses it: Accounts.
- Impact: vouchers and financial statements.
- Preconditions: bank transactions.

1. Action -> open Bank Book. -> bank movements. -> Impact check: receipts/payments. [ ] Pass [ ] Fail
2. Action -> filter date/account. -> matching lines. -> Impact check: Dashboard. [ ] Pass [ ] Fail
3. Action -> print/export. -> current data/export. -> Impact check: opening/closing values. [ ] Pass [ ] Fail
4. Negative -> invalid date/account. -> validation/empty. -> Impact check: no wrong data. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M50: Financial Statements

- Purpose: P&L, balance sheet અને cash-flow working reports.
- Who uses it: Accounts/Admin.
- Impact: Trial Balance and posted transactions.
- Preconditions: complete posted-period data.

1. Action -> open P&L period. -> income/expense/net profit. -> Impact check: Dashboard net profit. [ ] Pass [ ] Fail
2. Action -> open Balance Sheet/Cash Flow. -> report values. -> Impact check: voucher totals. [ ] Pass [ ] Fail
3. Action -> invalid period/no posted data. -> clear empty/error. -> Impact check: no stale values. [ ] Pass [ ] Fail
4. Negative -> permission denied. -> page/button hidden or 403. -> Impact check: no report access. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M51: GST

- Purpose: GST input/output/report data.
- Who uses it: Accounts/Admin.
- Impact: invoices, purchase invoice, GST Maintenance અને reports.
- Preconditions: GST transactions and rates.

1. Action -> open GST report/range. -> input/output totals. -> Impact check: invoice GST. [ ] Pass [ ] Fail
2. Action -> filter period. -> matching transactions. -> Impact check: Purchase/Sales pages. [ ] Pass [ ] Fail
3. Action -> export/print. -> report current period. -> Impact check: amounts match. [ ] Pass [ ] Fail
4. Negative -> invalid period/no GST data. -> validation/empty. -> Impact check: no mixed-period data. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M52: GST Maintenance

- Purpose: GST registration/rates/HSN/other GST setup.
- Who uses it: Accounts/Admin.
- Impact: Sales/Purchase GST calculation.
- Preconditions: valid GST legal data.

1. Action -> add GST registration/rate/HSN. -> maintenance list. -> Impact check: transaction GST options. [ ] Pass [ ] Fail
2. Action -> edit active rate/date. -> latest values. -> Impact check: future invoice. [ ] Pass [ ] Fail
3. Action -> duplicate/overlapping rate. -> warning/block. -> Impact check: no ambiguous rate. [ ] Pass [ ] Fail
4. Negative -> blank HSN/rate/invalid percentage. -> validation/error. -> Impact check: no record. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M53: Expenses

- Purpose: expense category, mode અને automatic voucher.
- Who uses it: Accounts/Admin.
- Impact: Dashboard, cash/bank, P&L અને vouchers.
- Preconditions: expense/category/cash/bank accounts.

1. Action -> record expense valid amount/mode. -> expense list. -> Impact check: voucher/cash bank/P&L. [ ] Pass [ ] Fail
2. Action -> edit expense. -> latest amount/note. -> Impact check: linked report/voucher. [ ] Pass [ ] Fail
3. Action -> category/account missing. -> validation/error. -> Impact check: no linked voucher. [ ] Pass [ ] Fail
4. Negative -> negative/zero/blank amount. -> save blocked. -> Impact check: no expense/voucher. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M54: Reports

- Purpose: consolidated stock, production, quality અને export reports.
- Who uses it: Management/Admin/departments.
- Impact: all source modules, Dashboard summary.
- Preconditions: source module data.

1. Action -> open report and select valid range. -> expected data. -> Impact check: source module values. [ ] Pass [ ] Fail
2. Action -> export CSV/print. -> correct current report. -> Impact check: row totals. [ ] Pass [ ] Fail
3. Action -> invalid/no data range. -> clear empty/error. -> Impact check: no stale export. [ ] Pass [ ] Fail
4. Negative -> role revoke export/print. -> button hidden or 403. -> Impact check: no unauthorized export. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M55: Notifications

- Purpose: persisted ERP alert inbox.
- Who uses it: permitted users/management.
- Impact: Dashboard/outstanding/action reminders.
- Preconditions: alert-generating data exists.

1. Action -> open Notifications. -> alert list/category/status. -> Impact check: source transaction. [ ] Pass [ ] Fail
2. Action -> mark alert Done. -> status update. -> Impact check: inbox filter. [ ] Pass [ ] Fail
3. Action -> generate/refresh alerts. -> matching pending conditions. -> Impact check: no duplicate stale. [ ] Pass [ ] Fail
4. Negative -> invalid/status permission. -> clear update error or hidden action. -> Impact check: no unauthorized Done. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

### M56: Backup & Audit

- Purpose: backup manifest history, audit log અને restore validation.
- Who uses it: Owner/Admin.
- Impact: audit trail visibility; restore does not execute full ERP restore.
- Preconditions: backup manifest/audit data available.

1. Action -> open history. -> records/list visible. -> Impact check: source module actions. [ ] Pass [ ] Fail
2. Action -> export audit JSON/print. -> downloadable/current data. -> Impact check: JSON fields match. [ ] Pass [ ] Fail
3. Action -> upload/validate restore JSON. -> valid/invalid metadata clear. -> Impact check: no database restore occurs automatically. [ ] Pass [ ] Fail
4. Negative -> invalid JSON/permission denied. -> clear error/403. -> Impact check: app/database unchanged. [ ] Pass [ ] Fail

Result: [ ] Pass [ ] Fail Notes: ____

## D. IMPACT TESTS

### IMPACT MAP

| A | B | Impact | Example |
|---|---|---|---|
| I1 Raw Material Master | Raw Material Stock | material options and low-stock settings | new material stock page dropdown |
| I2 BOM | Production Orders/Material Issue | recipe decides required raw materials | BOM line must issue |
| I3 Purchase Requisition | Purchase Orders | approved demand converts | Draft/Approved order created |
| I4 Purchase Order | GRN | approved qty limits receipt | over qty blocked |
| I5 GRN | Raw Stock/Purchase Invoice | accepted qty enters stock and billing | accepted 100 appears |
| I6 Purchase Invoice | Supplier Ledger/Cash/Reports | payable and GST update | balance decreases by payment |
| I7 Production Entry | Finished Goods | passed qty adds stock | passed 50 units visible |
| I8 Material Issue | Raw Stock/Production | BOM issue lowers raw stock | 10 kg issue deducts |
| I9 Sales Quotation | Sales Order | accepted quotation converts | pending order created |
| I10 Sales Order | Invoice/Finished Stock | reservation and billing availability | stock check before invoice |
| I11 Sales Invoice | Receipt/Dispatch/Ledger/GST | invoice creates receivable and tax | invoice balance/receipt allocation |
| I12 POS Billing | Stock/Invoice/Receipt/Voucher | atomic paid sale | stock and receipt update together |
| I13 Dispatch | Stock/Sales Return | dispatch stock outward | challan returnable |
| I14 Receipt | Invoice/Ledger/Cash | allocation closes balance | Paid status on full receipt |
| I15 Sales Return | Finished Stock/Invoice/Credit | return reverses stock/receivable | credit note created |
| I16 Worker Attendance | Worker Payments/Payroll | attendance feeds payroll | hours/summary update |
| I17 Users & Roles | all modules | View/Add/Edit/Delete/Print/Export enforce | menu and API block |
| I18 Expense/Voucher | Trial Balance/Statements | posted records affect reports | P&L expense updates |
| I19 Dealer Price | POS/Sales Invoice | effective valid price resolves | dealer-specific rate applied |
| I20 Barcode Management | Barcode Lookup/POS | barcode mapping enables lookup | valid scan finds product |

### I1: Raw Material Master -> Stock

- Create data in Raw Material Master; open Raw Material Stock and confirm it appears.
- Edit name/minimum stock in Master; confirm Stock latest details.
- Archive Master; confirm new movement entry excludes or flags record.
- Result: [ ] Pass [ ] Fail Notes: ____

### I2: BOM -> Production/Material Issue

- Create BOM for product; open Production and confirm recipe is available.
- Edit BOM qty; open Material Issue and confirm latest requirement.
- Archive/remove BOM line; confirm production cannot issue invalid recipe.
- Result: [ ] Pass [ ] Fail Notes: ____

### I3: Purchase Requisition -> Purchase Order

- Create/approve requisition; convert and open Purchase Orders.
- Edit requisition quantity; confirm conversion/update behavior follows screen rules.
- Cancel requisition; confirm order is not created or remains controlled.
- Result: [ ] Pass [ ] Fail Notes: ____

### I4: Purchase Order -> GRN

- Approve order; open GRN and confirm receivable qty.
- Edit order limit; confirm GRN max qty update.
- Cancel order; confirm GRN blocked.
- Result: [ ] Pass [ ] Fail Notes: ____

### I5: GRN -> Raw Stock/Purchase Invoice

- Post accepted GRN; open Raw Stock and Purchase Invoice.
- Edit only pre-posted details; confirm stock/billing rules.
- Return/rollback unsupported; confirm no duplicate accepted stock.
- Result: [ ] Pass [ ] Fail Notes: ____

### I6: Purchase Invoice -> Supplier Ledger

- Create invoice; open supplier ledger/outstanding.
- Edit posted period data if permitted; confirm balance/latest GST.
- Duplicate invoice; confirm blocked or no duplicate payable.
- Result: [ ] Pass [ ] Fail Notes: ____

### I7: Production Entry -> Finished Goods

- Post passed production; open Finished Goods.
- Edit/rework before posting; confirm correct stock result.
- Cancel/reverse if UI supports; confirm stock/result.
- Result: [ ] Pass [ ] Fail Notes: ____

### I8: Material Issue -> Raw Stock

- Issue BOM quantity; open Raw Stock movement.
- Return/waste quantity; confirm movement and available stock.
- Overissue; confirm no negative stock.
- Result: [ ] Pass [ ] Fail Notes: ____

### I9: Sales Quotation -> Sales Order

- Create/accept quotation; open Sales Orders and convert.
- Edit quotation rate/qty; confirm pending order data.
- Cancel quote; confirm no conversion or clear blocked state.
- Result: [ ] Pass [ ] Fail Notes: ____

### I10: Sales Order -> Invoice/Stock

- Confirm order; open Sales Invoices and create invoice.
- Edit remaining qty; confirm billed/reservation update.
- Cancel order; confirm reservation release.
- Result: [ ] Pass [ ] Fail Notes: ____

### I11: Sales Invoice -> Receipt/Dispatch/Ledger/GST

- Create GST invoice; open Receipts, Dispatch, ledger and GST.
- Record partial receipt/dispatch; confirm balances and remaining qty.
- Return/cancel where UI permits; confirm correct impact.
- Result: [ ] Pass [ ] Fail Notes: ____

### I12: POS -> Stock/Invoice/Receipt

- Complete paid POS sale; open Sales Invoice/Finished Goods/Receipts.
- Change quantity/paid mode; confirm each atomic result.
- Invalid barcode/stock; confirm no partial record.
- Result: [ ] Pass [ ] Fail Notes: ____

### I13: Dispatch -> Stock/Sales Return

- Create dispatch; open Finished Goods and Sales Return.
- Partial dispatch; confirm remaining and stock.
- Dispatch excess; confirm blocked.
- Result: [ ] Pass [ ] Fail Notes: ____

### I14: Receipt -> Invoice/Ledger/Cash

- Allocate receipt; open invoice, ledger and cash/bank.
- Partial receipt; confirm partial status.
- Full receipt; confirm paid status.
- Result: [ ] Pass [ ] Fail Notes: ____

### I15: Sales Return -> Stock/Invoice

- Post return; open Finished Goods and invoice.
- Change good/damaged split; confirm stock class/result.
- Duplicate/excess return; confirm block.
- Result: [ ] Pass [ ] Fail Notes: ____

### I16: Workforce -> Payroll

- Add attendance and payment; open Payroll Summary.
- Edit payment/attendance; confirm summary update.
- Remove/invalid entry; confirm no duplicate payroll.
- Result: [ ] Pass [ ] Fail Notes: ____

### I17: Users & Roles -> All Modules

- Create custom role and grant only View.
- Open module; confirm Add/Edit/Delete/Print/Export unavailable.
- Edit role to add permission; confirm access restored after reload.
- Revoke; confirm direct URL and API action blocked.
- Result: [ ] Pass [ ] Fail Notes: ____

### I18: Expense/Voucher -> Reports

- Post expense; open vouchers and P&L.
- Edit expense details if supported; confirm report updates.
- Delete/invalid expense; confirm no orphan voucher or clear error.
- Result: [ ] Pass [ ] Fail Notes: ____

### I19: Dealer Price -> POS/Sales

- Add active dealer price; open POS/Sales invoice.
- Edit validity/rate; confirm latest effective price.
- Expire/delete price; confirm standard/fallback behavior.
- Result: [ ] Pass [ ] Fail Notes: ____

### I20: Barcode Management -> Lookup/POS

- Register barcode; lookup and add through POS.
- Edit barcode mapping; confirm lookup latest product.
- Delete/archive barcode; confirm lookup not found.
- Result: [ ] Pass [ ] Fail Notes: ____

## E. END-TO-END FLOWS

### E1: Purchase-to-Stock

1. Login as Purchase/Store.
2. Create Supplier.
3. Create approved Purchase Requisition and Purchase Order.
4. Post GRN/Quality Check.
5. Confirm Raw Stock and create Purchase Invoice.
6. Record Supplier Payment.
7. Open Ledger/Cash Book and verify balances.
8. Result: [ ] Pass [ ] Fail Notes: ____

### E2: Production-to-Packing

1. Login as Production Supervisor.
2. Verify Finished Product and Raw Material masters.
3. Create BOM and Production Order.
4. Issue BOM materials.
5. Record Production Entry and QC.
6. Create rework if defective; otherwise pass production.
7. Open Packaging and post Packing Entry.
8. Confirm Finished Goods stock and Job Card status.
9. Result: [ ] Pass [ ] Fail Notes: ____

### E3: Sale-to-Cash

1. Login as Sales/Accounts.
2. Create Dealer/Customer and active Dealer Price.
3. Create quotation and convert to order.
4. Confirm stock and create Sales Invoice.
5. Create Dispatch.
6. Allocate Receipt/Payment.
7. Open Ledger, GST, Cash/Bank and Dashboard.
8. Confirm invoice balance and totals.
9. Result: [ ] Pass [ ] Fail Notes: ____

### E4: POS Counter Sale

1. Login at POS.
2. Register/lookup barcode.
3. Select customer and quantity; complete paid sale.
4. Confirm stock outward and invoice/receipt.
5. Open accounting voucher and ledger.
6. Repeat unknown barcode/insufficient stock test.
7. Result: [ ] Pass [ ] Fail Notes: ____

### E5: Sales Return and Reporting

1. Start from posted/paid dispatched invoice.
2. Create good/damaged Sales Return.
3. Confirm credit note and receivable/stock impact.
4. Open GST and Reports.
5. Open Financial Statements/Dashboard.
6. Confirm totals updated once only.
7. Result: [ ] Pass [ ] Fail Notes: ____

## F. SECURITY AND PERMISSION CHECKS

| Role | Expected access |
|---|---|
| Owner/Admin | all modules; role matrix editable; Admin read-only matrix rule/last Admin protection |
| Sales Team | sales, customer/dealer, pricing, dispatch, receipt; no purchase/production approval unless preset allows |
| Accounts Team | vouchers, ledger, trial, cash/bank, statements, GST, expenses/reports; operational edit restricted by preset |
| Store Manager | inventory, stock verification, barcodes; linked purchase/production pages by preset |
| Purchase Team | suppliers, requisition, order, GRN, invoice, return, supplier payment |
| Production Supervisor | BOM, production, job cards, material issue, QC, rework, packaging |
| Worker | limited assigned access; default preset should not expose Admin/Accounts |
| Custom role | only matrix-granted View/Add/Edit/Delete/Print/Export |

- Direct URL test: blocked route redirects/403 and toast.
- API test: unauthorized/blocked action clear 403; app no accidental logout.
- Session test: changed role after login may reduce access immediately.
- Export/Print test: hidden or blocked if permission absent.

## G. BUG LOG TABLE

| ID | Module | Steps to reproduce | Expected | Actual | Severity | Status |
|---|---|---|---|---|---|---|
| B1 | | | | | | |
| B2 | | | | | | |

## H. COVERAGE TABLE

| Module | Test block present (Y/N) | Impacts covered |
|---|---|---|
| Login | Y | M2/M56 permission |
| Dashboard | Y | I17/I18 |
| Logout | Y | M1 |
| Company & Branch | Y | transactions |
| Raw Material Master | Y | I1 |
| Finished Product Master | Y | I7/I10/I19 |
| Suppliers | Y | I4-I6 |
| Dealers & Customers | Y | I11/I14/I19 |
| Workers | Y | I16 |
| Chart of Accounts | Y | I18 |
| Users & Roles | Y | I17 |
| Raw Material Stock | Y | I1/I5/I8 |
| Physical Verification | Y | stock |
| Finished Goods | Y | I7-I13/I15 |
| Barcodes | Y | I20 |
| Barcode Management | Y | I20 |
| Purchase Requisition | Y | I3 |
| Purchase Orders | Y | I3/I4 |
| GRN & Quality Check | Y | I5 |
| Purchase Invoices | Y | I6 |
| Purchase Returns | Y | I6 |
| Supplier Payments | Y | I6/I18 |
| Bill of Materials | Y | I2/I8 |
| Production Orders | Y | I2 |
| Job Cards | Y | I2 |
| Material Issue | Y | I2/I8 |
| Production Entry | Y | I7 |
| Quality Control | Y | I7 |
| Quality Checkpoints | Y | I5/I7 |
| Rework | Y | I7 |
| Packaging Configuration | Y | packing flow |
| Packaging BOM | Y | packing flow |
| Packing Entry | Y | packing flow |
| Attendance | Y | I16 |
| Worker Payments | Y | I16/I18 |
| Sales Quotations | Y | I9 |
| Sales Orders | Y | I9/I10 |
| Sales Invoices | Y | I10-I15/I19 |
| POS Billing | Y | I12/I19/I20 |
| Delivery & Dispatch | Y | I11/I13 |
| Receipts | Y | I14 |
| Sales Returns | Y | I15 |
| Dealer Price List | Y | I19 |
| Payment Follow-up | Y | I14 |
| Dealer Portal | Y | I9/I19 |
| Vouchers & Ledgers | Y | I6/I11/I14/I18 |
| Trial Balance | Y | I18 |
| Cash Book | Y | I14/I18 |
| Bank Book | Y | I14/I18 |
| Financial Statements | Y | I18 |
| GST | Y | I11/I15 |
| GST Maintenance | Y | I11/I19 |
| Expenses | Y | I18 |
| Reports | Y | all source modules |
| Notifications | Y | source alerts |
| Backup & Audit | Y | audit/permission |

If any Coverage row has N, missing module tests add before finishing.

## I. FINAL SUMMARY TABLE

| Module | Total tests | Passed | Failed | Impact tests | Status |
|---|---:|---:|---:|---:|---|
| Login | 4 | 0 | 0 | 0 | Not executed |
| Dashboard | 4 | 0 | 0 | 0 | Not executed |
| Logout | 3 | 0 | 0 | 0 | Not executed |
| Company & Branch | 4 | 0 | 0 | 0 | Not executed |
| Raw Material Master | 4 | 0 | 0 | I1 | Not executed |
| Finished Product Master | 4 | 0 | 0 | I7,I10,I19 | Not executed |
| Suppliers | 4 | 0 | 0 | I4-I6 | Not executed |
| Dealers & Customers | 4 | 0 | 0 | I11,I14,I19 | Not executed |
| Workers | 4 | 0 | 0 | I16 | Not executed |
| Chart of Accounts | 4 | 0 | 0 | I18 | Not executed |
| Users & Roles | 4 | 0 | 0 | I17 | Not executed |
| Raw Material Stock | 4 | 0 | 0 | I1,I5,I8 | Not executed |
| Physical Verification | 4 | 0 | 0 | 0 | Not executed |
| Finished Goods | 4 | 0 | 0 | I7-I13,I15 | Not executed |
| Barcodes | 4 | 0 | 0 | I20 | Not executed |
| Barcode Management | 4 | 0 | 0 | I20 | Not executed |
| Purchase Requisition | 4 | 0 | 0 | I3 | Not executed |
| Purchase Orders | 4 | 0 | 0 | I3,I4 | Not executed |
| GRN & Quality Check | 4 | 0 | 0 | I5 | Not executed |
| Purchase Invoices | 4 | 0 | 0 | I6 | Not executed |
| Purchase Returns | 4 | 0 | 0 | I6 | Not executed |
| Supplier Payments | 4 | 0 | 0 | I6,I18 | Not executed |
| Bill of Materials | 4 | 0 | 0 | I2,I8 | Not executed |
| Production Orders | 4 | 0 | 0 | I2 | Not executed |
| Job Cards | 4 | 0 | 0 | I2 | Not executed |
| Material Issue | 4 | 0 | 0 | I2,I8 | Not executed |
| Production Entry | 4 | 0 | 0 | I7 | Not executed |
| Quality Control | 4 | 0 | 0 | I7 | Not executed |
| Quality Checkpoints | 4 | 0 | 0 | I5,I7 | Not executed |
| Rework | 4 | 0 | 0 | I7 | Not executed |
| Packaging Configuration | 4 | 0 | 0 | 0 | Not executed |
| Packaging BOM | 4 | 0 | 0 | 0 | Not executed |
| Packing Entry | 4 | 0 | 0 | 0 | Not executed |
| Attendance | 4 | 0 | 0 | I16 | Not executed |
| Worker Payments | 4 | 0 | 0 | I16,I18 | Not executed |
| Sales Quotations | 4 | 0 | 0 | I9 | Not executed |
| Sales Orders | 4 | 0 | 0 | I9,I10 | Not executed |
| Sales Invoices | 4 | 0 | 0 | I10-I15,I19 | Not executed |
| POS Billing | 4 | 0 | 0 | I12,I19,I20 | Not executed |
| Delivery & Dispatch | 4 | 0 | 0 | I11,I13 | Not executed |
| Receipts | 4 | 0 | 0 | I14 | Not executed |
| Sales Returns | 4 | 0 | 0 | I15 | Not executed |
| Dealer Price List | 4 | 0 | 0 | I19 | Not executed |
| Payment Follow-up | 4 | 0 | 0 | I14 | Not executed |
| Dealer Portal | 4 | 0 | 0 | I9,I19 | Not executed |
| Vouchers & Ledgers | 4 | 0 | 0 | I6,I11,I14,I18 | Not executed |
| Trial Balance | 4 | 0 | 0 | I18 | Not executed |
| Cash Book | 4 | 0 | 0 | I14,I18 | Not executed |
| Bank Book | 4 | 0 | 0 | I14,I18 | Not executed |
| Financial Statements | 4 | 0 | 0 | I18 | Not executed |
| GST | 4 | 0 | 0 | I11,I15 | Not executed |
| GST Maintenance | 4 | 0 | 0 | I11,I19 | Not executed |
| Expenses | 4 | 0 | 0 | I18 | Not executed |
| Reports | 4 | 0 | 0 | all | Not executed |
| Notifications | 4 | 0 | 0 | 0 | Not executed |
| Backup & Audit | 4 | 0 | 0 | 0 | Not executed |
