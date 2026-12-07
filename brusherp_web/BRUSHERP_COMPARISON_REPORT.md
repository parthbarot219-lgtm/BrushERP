# BrushERP Comparison Report

## Scope and evidence

- **Reference HTML:** `C:\Users\MTPC-366\Downloads\BrushERP Web – Siddhi Swastik Brush (2).html` (the authority for implemented reference behavior).
- **PDF:** “BrushERP – Gujarati Module Guide”, as supplied with the request. It describes intended modules and process links; it is not executable evidence.
- **Project:** Angular frontend under `src\app`. API calls target `https://localhost:7093/api`; the API server and database schema/implementation were not present in the inspected project tree. An Angular service method proves that the frontend calls an endpoint, not that the server applies the described side effects.
- **No project code was changed.** This report is the only file created for the audit.
- **UNVERIFIED** means the available frontend/PDF evidence cannot confirm the behavior, server-side rule, or database shape. HTML-only details below are read from its module definitions and functions; no behavior is inferred from module names alone.

## 1. Summary

| Measure | Result |
|---|---:|
| HTML `M` array records (main modules and submodules) | 65 |
| Records with a related project page, route, or service | 64 |
| Exact end-to-end matches established | 0 |
| Mapped but different/partial | 64 |
| Missing as a project workflow | 1 — Scan Log (`bsc`) |
| Extra standalone project pages/features | 2 — Login/authentication; Financial Statements page (the HTML has statement reports within Reports) |

“Mapped” does not mean complete parity: many Angular pages support a subset of the HTML’s fields/actions, and the API implementation is outside the inspected project. `delivery-challan` is an additional route-level exception: `/delivery-challan` resolves to the project’s planned-module placeholder, while the related Delivery Challan workflow is implemented under `/dispatch`.

The HTML is a single-page localStorage application with 65 module records, demo data, English/Hindi labels, calculations, automatic local stock/accounting side effects, printing and exports. Its storage read/write keys do not match, so saved changes do not reload as intended (details below). The Angular project is an API-backed frontend. It has a substantially broader set of real screens than placeholders suggest, but its service contracts do not prove that the configured server enforces the same rules or performs all side effects.

## 2. Module comparison

`Different (partial)` means there is a relevant project page/API, but field, action, workflow, calculation, presentation, or server-side parity is not established. Paths are relative to the project root.

| Module | HTML | Project | Status | Project file path |
|---|---|---|---|---|
| Dashboard (`dash`) | KPI dashboard derived from all local records | Dashboard exists; displays raw-material total, inactive count and low-stock count only | Different (partial) | `src\app\pages\dashboard\dashboard.ts` |
| Company & Branch (`co`) | Name, type, city, GSTIN, status | CRUD master with additional branch/address/contact fields | Different | `src\app\pages\core-master\core-master.ts`; `src\app\core\domain-classes\core-masters.ts` |
| Item Master (`item`) | Container for raw and finished item masters | Separate raw-material and finished-product pages | Different | `src\app\pages\raw-material-master\raw-material-master.ts`; `src\app\pages\core-master\core-master.ts` |
| Raw Material Stock (`rm`) | Inward/outward/adjustment/damaged/transfer ledger | Stock list and raw movements API | Different (partial) | `src\app\pages\inventory\raw-material-stock.ts`; `src\app\core\services\inventory.service.ts` |
| Finished Goods Management (`fgm`) | Stock summary, size, movement, ledger and barcode tabs | Finished goods stock/movement screens; not the same tab/report breadth | Different (partial) | `src\app\pages\inventory\finished-goods.ts`; `src\app\core\services\inventory.service.ts` |
| Purchase & Suppliers (`pur`) | Purchase-order workflow plus supplier subviews | Requisition and order screens; supplier master is separate | Different (partial) | `src\app\pages\purchasing\purchasing.ts`; `src\app\pages\core-master\core-master.ts` |
| Suppliers (`sup`) | Supplier contacts, terms, opening balance, active status | Supplier CRUD master | Different | `src\app\pages\core-master\core-master.ts`; `src\app\core\domain-classes\core-masters.ts` |
| Bill of Materials (`bom`) | Product/version/material quantities, wastage, labour and date | BOM line page/API | Different (partial) | `src\app\pages\manufacturing\bom.ts`; `src\app\core\services\manufacturing.service.ts` |
| Production Management (`po`) | Production order and eight-state flow | Production order page/status API; material availability/automatic transitions differ or are server-dependent | Different (partial) | `src\app\pages\manufacturing\production.ts`; `src\app\core\services\manufacturing.service.ts` |
| Job Cards (`job`) | Linked order/worker/times/status; generated from orders; printable | Job-card list API/page | Different (partial) | `src\app\pages\manufacturing\job-cards.ts`; `src\app\core\services\manufacturing.service.ts` |
| Quality Control (`qc`) | Inspection, checkpoint-derived status, rework/final acceptance | Inspection and quantity validation; accepted stock effect is server-dependent | Different (partial) | `src\app\pages\manufacturing\production-activity.ts`; `src\app\core\services\manufacturing.service.ts` |
| Packaging Management (`pk`) | Configuration, BOM, packing and consumption/cost tabs | Configuration/BOM/packing screens; HTML costing/negative-stock logic not evidenced in frontend | Different (partial) | `src\app\pages\manufacturing\packaging.ts`; `src\app\core\services\manufacturing.service.ts` |
| Worker Management (`wk`) | Fixed/piece-rate worker master and calculated earnings | Worker master plus attendance/payment pages | Different (partial) | `src\app\pages\core-master\core-master.ts`; `src\app\pages\finance\workforce.ts` |
| Sales & Invoices (`sal`) | Invoice, tax, receipts/outstanding and print/WhatsApp actions | Sales/quotation/order and invoice pages/API | Different (partial) | `src\app\pages\sales\sales.ts`; `src\app\pages\sales\invoices.ts`; `src\app\core\services\sales.service.ts` |
| Dealers & Customers (`dc`) | Dealer/customer profile and credit data | Dealer/customer CRUD master | Different | `src\app\pages\core-master\core-master.ts`; `src\app\core\domain-classes\core-masters.ts` |
| POS Billing (`pos`) | POS sale with payment choices and shared sales calculations | POS form, barcode lookup and estimated total; stock/accounting posting depends on API | Different (partial) | `src\app\pages\sales\pos-billing.ts`; `src\app\core\services\sales.service.ts` |
| Orders & Dispatch (`ord`) | Sales order and shipment tracking; picking/packing/challan print | Sales orders and delivery challans in separate pages | Different (partial) | `src\app\pages\sales\sales.ts`; `src\app\pages\sales\dispatch.ts` |
| Dealer Portal (`por`) | Dealer/product/price visibility/order-quantity demo records | Dealer Portal page exists; parity of customer authentication and ordering is unverified | Different (partial) | `src\app\pages\sales\dealer-portal.ts` |
| Parties & Ledgers (`led`) | Party ledger and balances | Party-ledger page/API | Different (partial) | `src\app\pages\finance\finance.ts`; `src\app\core\services\finance.service.ts` |
| Accounting & Finance (`acc`) | Vouchers, cash book, bank book, statements, outstanding | Vouchers, statements, trial balance and expenses are separate pages; cash/bank book parity not shown | Different (partial) | `src\app\pages\finance\finance.ts`; `src\app\pages\finance\reports.ts`; `src\app\pages\finance\financial-statements.ts` |
| GST Management (`gst`) | GST submodule navigation and linked GST calculations/reports | GST report page only; no project CRUD screens for the four HTML GST submodules | Different (partial) | `src\app\pages\finance\gst.ts`; `src\app\core\services\finance.service.ts` |
| Expenses (`exp`) | Expense form and category totals | Expense page/API | Different (partial) | `src\app\pages\finance\expenses.ts`; `src\app\core\services\finance.service.ts` |
| Returns & Credit Notes (`ret`) | Combined return/debit/credit-note record module | Purchase Returns and Sales Returns are separate | Different (partial) | `src\app\pages\purchasing\purchase-return.ts`; `src\app\pages\sales\sales-return.ts` |
| Barcode Management (`bar`) | Barcode register, lookup, operations and label printing | Barcode lookup page and POS lookup; no equivalent register/label workflow established | Different (partial) | `src\app\pages\inventory\barcode-lookup.ts`; `src\app\pages\sales\pos-billing.ts` |
| Reports (`rep`) | Inventory, production, sales, accounting, GST and other report catalogue | Sales/purchase/stock report page, CSV and print; narrower report set | Different (partial) | `src\app\pages\finance\reports.ts`; `src\app\pages\finance\trial-balance.ts` |
| Users & Roles (`rol`) | Name, mobile, role, active | User master includes username/full name/password/phone/role/status | Different | `src\app\pages\core-master\core-master.ts`; `src\app\core\domain-classes\core-masters.ts` |
| Notifications (`not`) | Local alert categories, severity and open/done state | Notification list/create/mark-done/generate API | Different (partial) | `src\app\pages\finance\notifications.ts`; `src\app\core\services\finance.service.ts` |
| Backup & Audit Log (`bak`) | JSON data backup/restore, reset demo data, local audit log | Audit and backup metadata; exports audit/manifest JSON; restore is validation/instructions, not data restore | Different | `src\app\pages\finance\backup-audit.ts`; `src\app\core\services\finance.service.ts` |
| Raw Material Master (`itemr`) | Code/name/category/unit/rate/GST/HSN/stock/supplier/location/status | CRUD raw-material master | Different | `src\app\pages\raw-material-master\raw-material-master.ts`; `src\app\core\services\raw-material.service.ts` |
| Finished Product Master (`itemf`) | Product identity, barcode/tax/prices/stocks/pack config/image/status | CRUD master with corresponding product fields | Different (partial) | `src\app\pages\core-master\core-master.ts`; `src\app\core\domain-classes\core-masters.ts` |
| Physical Verification (`pv`) | Count, difference, posted flag and stock adjustment | Draft CRUD and explicit post API; immutable posted records enforced in UI | Different (partial) | `src\app\pages\inventory\physical-verification.ts`; `src\app\core\services\inventory.service.ts` |
| Purchase Requisition (`pr`) | Date/item/quantity/required-by/requester/status | Create, approve/reject and convert to order | Different (partial) | `src\app\pages\purchasing\purchasing.ts`; `src\app\core\services\purchasing.service.ts` |
| GRN & Quality Check (`grn`) | PO, received/accepted quantities, QC result, challan, user | GRN form/API; client constrains source orders to approved/incomplete orders | Different (partial) | `src\app\pages\purchasing\grn.ts`; `src\app\core\services\purchasing.service.ts` |
| Purchase Invoice (`pinv`) | PO, invoice, billed quantity/rate/GST/due date and calculated balances | Invoice page/API includes account selections and tax/balance DTO fields | Different (partial) | `src\app\pages\purchasing\purchase-finance.ts`; `src\app\core\services\purchasing.service.ts` |
| Purchase Return & Debit Note (`pret`) | PO/qty/reason/remarks; calculated debit-note value | Return page/API includes invoice reference and quantities; stock/accounting effects server-dependent | Different (partial) | `src\app\pages\purchasing\purchase-return.ts`; `src\app\core\services\purchasing.service.ts` |
| Supplier Payment (`ppay`) | Supplier, mode, amount, invoice/reference/user | Supplier-payment page/API includes payment/payable account references | Different (partial) | `src\app\pages\purchasing\purchase-finance.ts`; `src\app\core\services\purchasing.service.ts` |
| Material Issue (`mi`) | Order/material/issued/returned/wastage with BOM requirement and stock checks | Issue page/API and adjustment validation; issue stock movement is server-dependent | Different (partial) | `src\app\pages\manufacturing\material-issue.ts`; `src\app\core\services\manufacturing.service.ts` |
| Production Entry (`pe`) | Order/worker/produced/accepted/wastage/labour | Production-entry form/API; worker earnings side effect is server-dependent | Different (partial) | `src\app\pages\manufacturing\production-activity.ts`; `src\app\core\services\manufacturing.service.ts` |
| Quality Checkpoint (`qcl`) | Inspection/checkpoint/result/defects/remarks | Checkpoint form/API; validation and CRUD depth differ | Different (partial) | `src\app\pages\manufacturing\quality-checkpoints.ts`; `src\app\core\services\manufacturing.service.ts` |
| Rework Entry (`qrw`) | Inspection, reworked-OK/failed quantities | Rework form/API and basic positive quantity validation | Different (partial) | `src\app\pages\manufacturing\production-activity.ts`; `src\app\core\services\manufacturing.service.ts` |
| Finished Goods Movement (`fg`) | Reserve/release/outward/return/damage/adjustment, condition and barcode | Finished-goods stock/movement API; equivalent action validation and automatic stock links are unverified | Different (partial) | `src\app\pages\inventory\finished-goods.ts`; `src\app\core\services\inventory.service.ts` |
| Packaging Configuration (`pkc`) | Product/customer/pack type/box/carton/status | Configuration API/form | Different (partial) | `src\app\pages\manufacturing\packaging.ts`; `src\app\core\services\manufacturing.service.ts` |
| Packaging BOM (`pkb`) | Configuration/material/level/quantity/wastage | BOM API/form | Different (partial) | `src\app\pages\manufacturing\packaging.ts`; `src\app\core\services\manufacturing.service.ts` |
| Packing Entry (`pkr`) | Date/configuration/pieces/worker/remarks | Packing-entry API/form; consumption/cost side effects unverified | Different (partial) | `src\app\pages\manufacturing\packaging.ts`; `src\app\core\services\manufacturing.service.ts` |
| Attendance (`wat`) | Worker/date/status/overtime/remarks | Attendance page/API | Different (partial) | `src\app\pages\finance\workforce.ts`; `src\app\core\services\finance.service.ts` |
| Advance & Payment (`wpy`) | Worker/date/type/amount/mode/remarks | Worker-payment page/API with wages/payments accounts | Different (partial) | `src\app\pages\finance\workforce.ts`; `src\app\core\services\finance.service.ts` |
| Sales Quotation (`sqt`) | Customer/product/qty/rate/discount/validity/status | Quotation form/API and status transitions; conversion is explicit | Different (partial) | `src\app\pages\sales\sales.ts`; `src\app\core\services\sales.service.ts` |
| Sales Order (`sor`) | Quote/customer/product/qty/rate/discount/delivery/status | Order form/API; quote conversion and confirmation are available | Different (partial) | `src\app\pages\sales\sales.ts`; `src\app\core\services\sales.service.ts` |
| Delivery Challan (`sdc`) | Invoice reference and transport/tracking/package fields | Delivery-challan implementation is under `/dispatch`; `/delivery-challan` is a placeholder route | Different (partial) | `src\app\pages\sales\dispatch.ts`; `src\app\app.routes.ts` |
| Receipt (`srp`) | Customer/invoice/payment mode/amount/reference | Receipt API/page includes invoice/payment-account allocation data | Different (partial) | `src\app\pages\sales\receipts.ts`; `src\app\core\services\sales.service.ts` |
| Sales Return & Credit Note (`sret`) | Invoice/qty/reason/good-or-damaged condition | Return API/page includes condition and credit/tax DTOs; stock/tax reversal server behavior unverified | Different (partial) | `src\app\pages\sales\sales-return.ts`; `src\app\core\services\sales.service.ts` |
| Dealer Price List (`dpr`) | Dealer/product/rate/discount/valid-from | Create/update API includes validity range and status | Different (partial) | `src\app\pages\sales\dealer-price-list.ts`; `src\app\core\services\sales.service.ts` |
| Payment Follow-up (`dfu`) | Dealer/note/promised date/amount/status | Create/update follow-up API/page | Different (partial) | `src\app\pages\sales\payment-follow-up.ts`; `src\app\core\services\sales.service.ts` |
| Chart of Accounts (`coa`) | Code/name/group/subgroup/opening balance | CRUD master adds system-account and status fields | Different | `src\app\pages\core-master\core-master.ts`; `src\app\core\domain-classes\core-masters.ts` |
| Voucher (`vch`) | Date/type/debit-credit accounts/amount/party/narration/reference/user; reversals | Voucher creation/list API; no voucher reversal method is exposed in the inspected frontend service | Different (partial) | `src\app\pages\finance\finance.ts`; `src\app\core\services\finance.service.ts` |
| GST Registration (`gsr`) | GSTIN/legal/trade names/state/type/date/frequency/address/status | GST report only; no registration CRUD page found | Different (partial) | `src\app\pages\finance\gst.ts` |
| GST Rate (`grt`) | Rate/description/status | GST report only; no rate-maintenance page found | Different (partial) | `src\app\pages\finance\gst.ts` |
| HSN Master (`hsn`) | HSN/description/GST rate/UQC | GST report only; no HSN-maintenance page found | Different (partial) | `src\app\pages\finance\gst.ts` |
| Other GST Entry (`gsa`) | Date/input-or-output/party/GSTIN/taxable/GST/tax type/remarks | GST report only; no manual-entry page found | Different (partial) | `src\app\pages\finance\gst.ts` |
| Scan Log (`bsc`) | Date/product/barcode/action/quantity/reference/user; history for scans/labels | No scan-log model, list page, or scan-history API found; barcode lookup exists separately | Missing | No matching project file; lookup only: `src\app\pages\inventory\barcode-lookup.ts` |

## 3. HTML field/schema contract and detailed differences

### Type legend

The HTML uses compact field codes: `t` text; `n` number; `d` date; `s` select; `r` raw material reference; `f` finished-product reference; `p` production-order reference; `w` worker reference; `v` BOM version reference; `z` date-time; `m` customer/dealer reference; `q` supplier reference; `h` sales-order reference; `o` purchase-order reference; `x` inspection reference; `k` customer reference for packaging; `y` packaging-configuration reference; `e` sales-invoice/delivery reference; `g` invoice reference; `a` account reference; `u` item reference; `i` image. A colon suffix on `s` lists select choices. The array does **not** declare per-field required flags. A trailing `1` on a module record marks a submodule; it is not a required-field flag. `mk()` initializes blank selects to their first option and seeds demo records, but this is not evidence that every form has the same default.

### All 65 HTML module records (keys, labels, fields and options)

`—` means the module is a container/report or its fields are provided by child tabs.

| Key — HTML label (English / Hindi) | HTML fields (`key:type[:options]`) |
|---|---|
| `dash` — Dashboard / डैशबोर्ड | — |
| `co` — Company & Branch / कंपनी और शाखा | `name:t, type:s[Head Office/Branch/Godown], city:t, gstin:t, status:s[Active/Pending]` |
| `item` — Item Master / आइटम मास्टर | —; child modules `itemr`, `itemf` |
| `rm` — Raw Material Stock / कच्चा माल स्टॉक | `date:d, item:r, movement:s[Opening/Adjust +/Adjust -/Damaged/Transfer], qty:n, rate:n, reference:t, from_location:t, to_location:t, remarks:t, user:t` |
| `fgm` — Finished Goods Management / तैयार माल प्रबंधन | —; child `fg` and finished-goods tabs |
| `pur` — Purchase & Suppliers / खरीद और सप्लायर | `date:d, supplier:q, item:r, qty:n, rate:n, pr_ref:t, expected:d, status:s[Draft/Approved/Cancelled]` |
| `sup` — Suppliers / सप्लायर | `name:t, contact_person:t, phone:t, email:t, gstin:t, address:t, city:t, state:t, payment_terms:s[Advance/7 days/15 days/30 days], opening_balance:n, status:s[Active/Inactive]` |
| `bom` — Bill of Materials / बिल ऑफ मटेरियल | `product:t, version:t, material:t, qty_per_pc:n, wastage_pct:n, labour:n, effective:d` |
| `po` — Production Management / उत्पादन प्रबंधन | `date:d, product:f, size:t, qty:n, bom_version:v, planned_start:d, expected_completion:d, worker:w, status:s[Draft/Approved/Material Pending/Ready for Production/In Progress/Quality Checking/Completed/Cancelled]` |
| `job` — Job Cards / जॉब कार्ड | `order_ref:p, worker:w, start_time:z, completion_time:z, status:s[Not Started/In Progress/Completed], remarks:t` |
| `qc` — Quality Control / गुणवत्ता नियंत्रण | `date:d, order_ref:p, inspector:t, inspected_qty:n, passed_qty:n, rework_qty:n, rejected_qty:n, remarks:t, user:t` |
| `pk` — Packaging Management / पैकेजिंग प्रबंधन | —; children `pkc`, `pkb`, `pkr` |
| `wk` — Worker Management / कर्मचारी प्रबंधन | `name:t, phone:t, address:t, joining_date:d, pay_type:s[Fixed Salary/Piece Rate], monthly_salary:n, piece_rate:n, status:s[Active/Inactive]` |
| `sal` — Sales & Invoices / बिक्री और इनवॉइस | `date:d, customer:m, order_ref:t, product:f, qty:n, rate:n, discount_pct:n, gst_pct:n, payment:s[Credit/Cash/Bank Transfer/UPI/Cheque], paid_now:n, billing_address:t, shipping_address:t` |
| `dc` — Dealers & Customers / डीलर और ग्राहक | `code:t, business_name:t, contact_person:t, mobile:t, whatsapp:t, email:t, gstin:t, state:t, city:t, address:t, credit_limit:n, payment_terms:s[Advance/Cash on delivery/7 days/15 days/30 days/45 days], category:s[Dealer/Distributor/Retail Customer], opening_balance:n, status:s[Active/Inactive]` |
| `pos` — POS Billing / पीओएस बिलिंग | Shared fields: `date:d, customer:t, product:f, qty:n, rate:n, discount_pct:n, gst_pct:n, cost:n, payment:s[Cash/Bank/UPI/Cheque/Credit]`; POS-specific form fields/actions are also implemented in the HTML |
| `ord` — Orders & Dispatch / ऑर्डर और डिस्पैच | `date:d, order_ref:h, qty:n, transport:t, lr_no:t, vehicle:t, parcels:n, weight_kg:n, freight:n, delivery_status:s[Packed/Dispatched/In Transit/Delivered], remarks:t` |
| `por` — Dealer Portal / डीलर पोर्टल | `dealer:t, product:t, price:n, visible:s[Yes/No], order_qty:n` |
| `led` — Parties & Ledgers / पार्टी खाता | `date:d, party:t, narration:t, debit:n, credit:n` |
| `acc` — Accounting & Finance / लेखा और वित्त | —; vouchers, cash/bank books, statements and outstanding views |
| `gst` — GST Management / जीएसटी प्रबंधन | —; children `gsr`, `grt`, `hsn`, `gsa` |
| `exp` — Expenses / खर्च | `date:d, category:s[Rent/Electricity/Salary/Labour/Transport/Fuel/Packaging/Repairs/Telephone/Office/Misc], mode:s[Cash/Bank/UPI], amount:n, note:t` |
| `ret` — Returns & Credit Notes / रिटर्न / क्रेडिट नोट | `date:d, type:s[Sales Return/Purchase Return/Damaged/Credit Note/Debit Note/Refund], party:t, item:t, qty:n, amount:n` |
| `bar` — Barcode Management / बारकोड प्रबंधन | `kind:s[Box/Carton/Raw material], item:u, barcode:t, remarks:t` |
| `rep` — Reports / रिपोर्ट | —; multiple report families and date ranges |
| `rol` — Users & Roles / यूज़र और रोल | `name:t, mobile:t, role:s[Owner/Accountant/Store Manager/Production Supervisor/Worker], active:s[Yes/No]` |
| `not` — Notifications / सूचनाएँ | `date:d, alert:s[Low Raw Material/Low Finished Goods/Pending Production/Pending QC/Pending Dispatch/Dealer Outstanding/Supplier Outstanding/Credit Limit/Payment Due/Backup Failure], detail:t, level:s[High/Medium/Low], state:s[Open/Done]` |
| `bak` — Backup & Audit Log / बैकअप और ऑडिट | —; JSON backup/restore, reset and audit log |
| `itemr` — Raw Material Master / कच्चा माल मास्टर | `code:t, name:t, category:s[Bristles/Handles/Ferrule/Adhesive/Roller Parts/Packaging/Other], unit:s[Kg/Gm/Pcs/Ltr/Mtr/Box], purchase_rate:n, gst_pct:n, hsn:t, min_stock:n, opening_stock:n, preferred_supplier:t, storage_location:t, status:s[Active/Inactive]` |
| `itemf` — Finished Product Master / तैयार माल मास्टर | `code:t, name:t, category:s[Paint Brushes/Paint Rollers/Roller Refills/Other Manufacturing Products], brand:t, size:t, variant:t, unit:s[Pcs/Dozen/Box/Carton/Set], barcode:t, hsn:t, gst_pct:n, std_price:n, dealer_price:n, distributor_price:n, retail_price:n, min_stock:n, opening_stock:n, pack_config:t, image:i, status:s[Active/Inactive]` |
| `pv` — Physical Verification / भौतिक सत्यापन | `date:d, item:r, counted_qty:n, remarks:t, posted:s[No/Yes], user:t` |
| `pr` — Purchase Requisition / पर्चेज़ माँग | `date:d, item:r, qty:n, required_by:d, requested_by:t, status:s[Open/Approved/Converted/Rejected]` |
| `grn` — GRN & Quality Check / GRN और QC | `date:d, po_ref:o, received_qty:n, accepted_qty:n, qc_result:s[Passed/Partly Accepted/Failed], challan_no:t, remarks:t, user:t` |
| `pinv` — Purchase Invoice / पर्चेज़ इनवॉइस | `date:d, invoice_no:t, po_ref:o, qty_billed:n, rate:n, gst_pct:n, due_date:d` |
| `pret` — Purchase Return & Debit Note / पर्चेज़ रिटर्न / डेबिट नोट | `date:d, po_ref:o, qty:n, reason:s[Quality/Damaged/Wrong item/Excess], remarks:t, user:t` |
| `ppay` — Supplier Payment / सप्लायर भुगतान | `date:d, supplier:q, mode:s[Cash/Bank Transfer/UPI/Cheque], amount:n, invoice_no:t, reference:t, user:t` |
| `mi` — Material Issue / मटेरियल इश्यू | `date:d, order_ref:p, material:r, issued_qty:n, returned_qty:n, wastage_qty:n, remarks:t, user:t` |
| `pe` — Production Entry / प्रोडक्शन एंट्री | `date:d, order_ref:p, worker:w, produced_qty:n, accepted_qty:n, wastage_qty:n, labour_charges:n, remarks:t, user:t` |
| `qcl` — Quality Checkpoint / क्वालिटी चेकपॉइंट | `inspection_ref:x, checkpoint:s[Brush Bristle Quality/Bristle Fixing/Handle Quality/Ferrule Fitting/Glue Quality/Finishing/Size Verification/Packaging Quality/Roller Fabric Quality/Roller Frame Quality], result:s[Passed/Failed/Rework Required], defect_qty:n, remarks:t` |
| `qrw` — Rework Entry / रीवर्क एंट्री | `date:d, inspection_ref:x, reworked_ok_qty:n, reworked_fail_qty:n, remarks:t, user:t` |
| `fg` — Finished Goods Movement / तैयार माल मूवमेंट | `date:d, product:f, movement:s[Reserve/Release Reservation/Outward/Sales Return/Damaged/Adjust +/Adjust -], qty:n, condition:s[NA/Good/Damaged], reference:t, barcode:t, remarks:t, user:t` |
| `pkc` — Packaging Configuration / पैकिंग कॉन्फ़िग | `product:f, config_name:t, customer:k, individual_pack:s[Poly bag/Blister pack/Shrink wrap/None], pieces_per_box:n, boxes_per_carton:n, status:s[Active/Inactive]` |
| `pkb` — Packaging BOM / पैकेजिंग BOM | `config_ref:y, material:r, level:s[Individual/Box/Carton], qty_per_unit:n, wastage_pct:n` |
| `pkr` — Packing Entry / पैकिंग एंट्री | `date:d, config_ref:y, pieces_packed:n, worker:w, remarks:t, user:t` |
| `wat` — Attendance / हाज़िरी | `date:d, worker:w, status:s[Present/Half Day/Absent/Paid Leave], overtime_hours:n, remarks:t` |
| `wpy` — Advance & Payment / एडवांस और भुगतान | `date:d, worker:w, type:s[Advance/Salary Payment/Wage Payment], amount:n, mode:s[Cash/Bank Transfer/UPI], remarks:t` |
| `sqt` — Sales Quotation / कोटेशन | `date:d, customer:m, product:f, qty:n, rate:n, discount_pct:n, valid_until:d, status:s[Open/Accepted/Rejected/Expired/Converted]` |
| `sor` — Sales Order / सेल्स ऑर्डर | `date:d, customer:m, product:f, qty:n, rate:n, discount_pct:n, delivery_date:d, status:s[Pending Confirmation/Confirmed/Cancelled]` |
| `sdc` — Delivery Challan / डिलीवरी चालान | `date:d, invoice_ref:e, transport:t, lr_no:t, vehicle:t, parcels:n, weight_kg:n, remarks:t` |
| `srp` — Receipt / रसीद | `date:d, customer:m, invoice_ref:g, mode:s[Cash/Bank Transfer/UPI/Cheque], amount:n, reference:t, user:t` |
| `sret` — Sales Return & Credit Note / सेल्स रिटर्न / क्रेडिट नोट | `date:d, invoice_ref:e, qty:n, reason:s[Damaged/Wrong item/Quality issue/Excess/Other], condition:s[Good/Damaged], remarks:t, user:t` |
| `dpr` — Dealer Price List / डीलर रेट | `dealer:m, product:f, rate:n, discount_pct:n, valid_from:d` |
| `dfu` — Payment Follow-up / भुगतान फॉलो-अप | `date:d, dealer:m, note:t, promised_date:d, promised_amount:n, status:s[Open/Done]` |
| `coa` — Chart of Accounts / खाता सूची | `code:t, name:t, group:s[Assets/Liabilities/Capital/Income/Expenses], sub_group:t, opening_balance:n` |
| `vch` — Voucher / वाउचर | `date:d, type:s[Journal/Payment/Receipt/Contra/Purchase/Sales/Debit Note/Credit Note], debit_account:a, credit_account:a, amount:n, party:t, narration:t, reference:t, user:t` |
| `gsr` — GST Registration / जीएसटी पंजीकरण | `gstin:t, legal_name:t, trade_name:t, state:t, registration_type:s[Regular/Composition], registration_date:d, filing_frequency:s[Monthly/Quarterly], address:t, status:s[Active/Cancelled]` |
| `grt` — GST Rate / जीएसटी दर | `rate:n, description:t, status:s[Active/Inactive]` |
| `hsn` — HSN Master / HSN मास्टर | `hsn:t, description:t, gst_rate:n, uqc:t` |
| `gsa` — Other GST Entry / अन्य GST एंट्री | `date:d, type:s[Output/Input], party:t, gstin:t, taxable:n, gst_pct:n, tax_type:s[CGST+SGST/IGST], remarks:t` |
| `bsc` — Scan Log / स्कैन लॉग | `date:d, product:t, barcode:t, action:s[Lookup/Stock inward/Stock outward/Sales billing/Packaging/Label printed], qty:n, reference:t, user:t` |

### Project fields, calculations, statuses and actions

1. **Master definitions differ from the HTML schema.** The project defines seven core CRUD masters (`company-branch`, `finished-product`, `supplier`, `dealer-customer`, `worker`, `chart-of-account`, `app-user`). Notable field differences:
   - Company & Branch adds `parentId`, state, address, phone and email; HTML `co` defines only name/type/city/GSTIN/status. The project type choices match, while its status options are `Active/Inactive` rather than HTML’s `Active/Pending`.
   - Supplier payment-term choices match (`Advance/7/15/30 days`); supplier opening balance and contact fields are represented.
   - Finished Product Master contains the HTML identity, category, price, barcode, stock and packaging concepts. Project field names are camelCase (`standardPrice`, `packConfiguration`, `imageUrl`); HTML uses `std_price`, `pack_config`, `image`. Project image is an image URL string, not an uploaded image field in the schema. Project columns show only a subset of fields.
   - Dealer/customer fields broadly match; naming differs (`businessName`, `mobile`, etc.). Available categories and payment terms match the HTML choices. Project `status` uses Active/Inactive.
   - Worker fields broadly match HTML. `pieceRate` is present in the master definition.
   - Chart of Accounts adds `isSystem` and a status field; HTML’s `coa` record has no status field.
   - Users & Roles differs materially: project requires username/full name and exposes password/phone/status; HTML schema is name/mobile/role/active. Role options match.
   - Required flags/defaults in Angular are expressed by `CORE_MASTERS` and reactive-form validators; the HTML `M` descriptors themselves contain no required metadata. Exact per-field required/default equivalence is therefore not one-to-one.
2. **Operational forms and DTOs** include purchase requisition/order/GRN/invoice/return/payment; BOM/production/job/material issue/production entry/QC/checkpoint/rework; packaging configuration/BOM/packing; sales quotation/order/invoice/POS/receipt/challan/return/dealer price/follow-up; stock/verification/movements; accounting/expenses/worker/payments/notifications/backup. API contracts frequently use IDs where HTML uses labels/references, and add accounting IDs, tax breakdowns, movement IDs, audit metadata or derived quantities.
3. **Calculations directly visible in project frontend:** POS estimated total = quantity × rate less discount plus product GST; POS rejects paid amount over total and requires a payment account for a positive payment. Sales invoice rejects quantity above pending uninvoiced quantity. Dispatch rejects quantity above the selected invoice’s remaining unshipped amount. Sales-order confirmation asks the API to confirm and refreshes stock; availability is displayed from the stock response. Material issue adjustment prevents returned plus wastage quantity from exceeding issued quantity less prior returns/wastage. QC checks passed + rework + rejected equals inspected. Checkpoint validation requires zero defects for Passed and positive defects otherwise. These are not proof that the server repeats the validations.
4. **HTML-only calculations not reproduced in the inspected frontend:** weighted-average raw-material ledger/value; raw-material/supplier/customer balances; purchase pending/accepted/rejected/billed quantities; purchase tax, debit-note and payment status; BOM material requirement `order quantity × BOM quantity per piece × (1 + wastage%)`; production/job/reject/pending/labour totals; QC checkpoint-derived result, accepted/rework/rejected final quantities; worker earnings/advance/payment/pending wages; packaging units/consumption/cost and negative-stock blocking; dealer pricing/credit utilization; sales invoice GST split (CGST+SGST vs IGST), customer outstanding and credit check; dispatched/invoiced/order stages; chart-of-account balance, voucher status/reversal; GST return input/output set-off; report formulas for valuation, production cost, wastage, rejection, margin, P&L, balance sheet and cash/bank books. Server parity: **UNVERIFIED**.
5. **Status/action parity:** HTML supports generic add/edit/delete/CSV on modules with records, plus domain-specific status actions, conversion, posting, reversal, print and report export. Project APIs/forms show create operations for many operational records, selected status updates/conversions, and edit/delete only where specifically exposed (e.g. core masters and physical verification drafts). The service interfaces do not expose general update/delete for most transactional records or voucher reversal. Project print/export is narrower: report CSV/print and selected print pages are present; HTML includes invoice, challan, picking/packing list, job card, barcode/box/carton labels, CSV, and printable HTML report export. Feature parity is therefore different/partial.
6. **Language:** HTML navigation and common action labels support English and Hindi through `lang` and bilingual module labels. No equivalent English/Hindi switch or translated form schema was found in the Angular project. Project language parity is different.
7. **Reference HTML persistence defect:** `init()` reads localStorage key `berp13`, while `sv()` writes to `berp12`; reset also removes `berp12`. As written, ordinary saved changes and a restored backup are not reloaded by `init()` on refresh. This is confirmed directly from the reference code, so “HTML localStorage persistence” is its intended design, not reliable observed persistence.

## 4. Linking comparison

| Link / business flow | HTML behavior | Project behavior evidenced | Same? |
|---|---|---|---|
| Purchase Requisition → Purchase Order → GRN → Purchase Invoice → Supplier Payment | Requisition can convert to PO; approved PO is received, invoiced and paid; derived balances/status update from linked local records | Requisition conversion and separate APIs/pages exist; downstream linking is represented by IDs/DTOs. Full server transition/consistency rules are not in workspace | Partial; server effects UNVERIFIED |
| GRN accepted quantity → Raw Material Stock | `rmAll()` adds accepted qty as Purchase Inward; rejected qty does not enter stock | GRN API and stock/movement APIs exist; GRN DTO has `movementId` | UI link present; automatic stock effect UNVERIFIED |
| Purchase Return → stock decrease + Debit Note + Supplier payable | Purchase return is added as Return to Supplier; debit value and supplier balance reduce | Return API DTO has `movementId`, debit fields; no server code inspected | UNVERIFIED |
| Physical Verification → +/- Raw Material Stock | Posting compares counted and ledger qty, emits Adjust +/− movement and marks posted | Explicit post endpoint and posted-state UI; server creates movement per contract only | Partial; server movement UNVERIFIED |
| Item Master → Purchase, Stock, BOM, Production, Packaging, Sales, Barcode, GST | Shared local item/product records drive references, rates, GST, stock and reports | Master-data APIs feed these UI forms; actual referential integrity in database unavailable | Frontend references present; database/link enforcement UNVERIFIED |
| BOM → Production Order → Material Issue | BOM version linked to order; requirement includes quantity × BOM qty × wastage | BOM/production/material issue APIs/pages; client handles order selection, but exact requirement calculation and shortage behavior not evidenced on project side | Different; server rule UNVERIFIED |
| Material Issue → stock decrease + “Ready for Production” / “Material Pending” | All BOM materials are checked before issue; shortage issues nothing and sets Material Pending; success issues material and sets Ready for Production | Material issue API and order status update API exist; frontend form provides issue history/adjustments, but automatic status/stock posting not evidenced | UNVERIFIED |
| Production Order → Job Card → Production Entry → QC → Rework | Job card created for new order; production entries feed QC; QC/rework determine final saleable quantity | All corresponding pages/services exist; no client-side job-card auto-generation or linked final stock calculation established | Partial; server automation UNVERIFIED |
| QC accepted qty → Finished Goods inward (rejected excluded) | `fgAll()` brings final accepted QC quantity into stock and tracks rejected separately | QC and finished goods services exist; QC DTO has movement ID; movement result is server-dependent | UNVERIFIED |
| Production Entry labour → Worker piece-rate earnings | Piece-rate earned from production labour; fixed salary from attendance calculation | Production entries and worker payment/attendance APIs exist; frontend does not calculate the same earned/pending payroll totals | Different; server calculation UNVERIFIED |
| Attendance → Fixed salary; Advance/Payment → pending wages | Present/paid leave = 1 day, half day = 0.5, absent = 0; monthly salary uses days/26; advances and payments reduce pending | Attendance and payment pages/API exist; calculation is not exposed in inspected frontend | Different; server calculation UNVERIFIED |
| Packaging Configuration → BOM → Packing Entry → stock decrease + packing cost | Packing BOM consumption scales individual/box/carton units, includes wastage, checks negative stock, and contributes cost | Three pages/APIs exist, with material IDs; no matching client calculation/negative-stock check found | Partial; effects UNVERIFIED |
| Quotation → Sales Order → Sales Invoice → Dispatch → Delivery Challan | Quotation converts to order; order can be invoiced/dispatched; printable challan | Quote conversion, orders, invoices and delivery challans exist; delivery challan implemented at `/dispatch`, while `/delivery-challan` is a placeholder | Partial |
| Sales Invoice / POS → Finished Goods outward, Customer outstanding, GST output | HTML sales flow updates stock, invoice balance/customer outstanding, GST and auto voucher | Sales/POS API calls include account IDs and stock refresh/DTOs; server-side stock, ledger, tax and voucher effects absent from source | UNVERIFIED |
| Receipt → Customer outstanding decrease → Accounting | Receipt allocations reduce outstanding and are reflected in accounting | Receipt form/API supports invoices, allocations/accounts; auto-posting on server not inspectable | Partial; automatic accounting UNVERIFIED |
| Sales Return: Good/Damaged → stock buckets + Credit Note + GST reversal | Good return restores usable stock; damaged return is tracked separately; credit note and GST reversal are calculated | Return API carries condition, credit/tax/movement identifiers; backend treatment is not present | UNVERIFIED |
| Dealer Price List → `priceFor` in Sales/POS; credit limit | HTML selects latest effective dealer price, otherwise category price; blocks over-credit sales | Dealer price CRUD, sales/POS and creditLimit fields exist; frontend POS defaults to standard price and does not implement HTML price lookup/creditChk | Different; API behavior UNVERIFIED |
| Barcode → lookup/inward/outward/billing/packaging/label | Barcode mode logs scans, supports raw/product/box/carton scale, stock operations, billing, packaging and labels | Lookup page and POS lookup exist; no scan log route/list, label workflow, or equivalent all-mode client workflow found | Different; scan-log workflow missing |
| `autoJV` → Sales/POS, Receipt, Purchase Invoice, Supplier Payment, Purchase Return, Expenses, Worker advance/payment, Material Issue, Packaging consumption, Production labour, QC inward, Sales Return | HTML invokes automatic journal voucher creation for linked business events | Finance APIs and source component calls exist, but no `autoJV` implementation or backend source found | UNVERIFIED |
| GST: Sales output, Purchase input, CGST+SGST vs IGST, GSTR-1/3B working | HTML derives GST datasets from sales/POS/returns/purchases/manual GST, splits interstate tax and offsets input against output | GST report endpoint and report page exist; setup/master/other-entry screens are missing; GST computation is server-side/unverified | Different/partial |
| Dashboard / Reports / Notifications | Dashboard derives operational figures; report catalogue includes stock, production, sales, finance and GST; notifications include low stock, pending stages, balances/credit/payment/backup alerts | Dashboard uses raw-material API only; report page covers sales/purchase/stock subsets; notification API has category/status fields and generate endpoint | Different/partial |
| Backup / Audit / Reset demo data | JSON download and restore replace local demo dataset; audit local edits; reset removes stored data and reloads seeds | Audit/backup metadata APIs and JSON audit/manifest exports exist; restore only validates a manifest and directs user to controlled SQL Server restore; no demo-reset flow found | Different; project restore/reset missing |

## 5. Logic/function comparison

| HTML function / logic | HTML responsibility | Project comparison |
|---|---|---|
| `autoJV` | Creates accounting vouchers for linked operational transactions | No matching frontend helper found. API posting behavior is **UNVERIFIED** |
| `led`, `rmAll` | Raw-material movement ledger, current quantity and average-rate/value calculations, with GRN, returns, material and packaging movements included | Project has raw stock/movement endpoints and stock DTOs; identical weighted-average/aggregation logic not in inspected frontend |
| `fgT`, `fgRows`, `fgSale`, `fgNeg`, `negChk` | Finished stock/available/reserved/damaged/rejected calculations, sales issue and negative-stock blocking | Stock/movement API calls exist; no equivalent comprehensive client-side logic confirmed; server checks **UNVERIFIED** |
| `bomOf`, `req` | Selects matching BOM/version and calculates required quantity with wastage | BOM and production APIs exist; matching formula implementation in frontend not found |
| `mkjob`, `jv`, `CALC.job` | Auto-generates job cards and derives material/production/labour totals | Job-card list is present; automatic creation and calculated printable card parity not established |
| `qlines`, `qst`, `CALC.qc` | Creates product-specific checkpoints and calculates checkpoint result, accepted, rework and rejected totals | QC/checkpoint/rework components and APIs exist; the project validates inspection arithmetic but HTML-equivalent derived stock logic is unverified |
| `pkCons`, `pkCost`, `pkProd`, `pkNeg`, `units` | Packaging consumption, per-piece costs, production packaging cost and shortage blocking | Packaging forms/services exist; equivalent frontend formulas/checks not found |
| `priceFor`, `creditChk` | Dealer-price selection and credit-limit enforcement | Dealer price list and credit limit fields exist; POS page uses standard product price and has no corresponding visible price/credit rule |
| `prodCost`, `fgCost` | Standard/actual production and finished-goods costing | Finished stock DTOs exist, but matching costing logic is not in inspected Angular code |
| `gstData`, `gstNet` | Builds GST transactions and calculates input/output net tax and tax set-off | GST report endpoint exists; server formula and exact GSTR-1/3B support cannot be checked |
| `cashbook`, `glLines`, `tbMap`, `led` | Cash/bank books, trial balance/account balances and party ledgers | Party ledger, trial-balance, statements and voucher APIs exist; cash/bank book parity and server calculations unverified |
| `findBc`, `scanDo` | Barcode resolution and scan modes; records barcode action/history | Barcode lookup API/page exists; scan logging, modes and labels are not represented by a project Scan Log module |
| `xcsv`, `xpdf`, `csv` | CSV export and printable HTML report export | Sales/purchase CSV and print actions exist in reports; broad module-level CSV and HTML-to-print report export are not established |
| `bak`, `aud` | JSON data backup/restore, demo reset and local audit records | Audit/backup metadata and JSON exports exist; actual DB restore/reset is not implemented by the visible backup page |
| `dash`, `RPL` | Dashboard metrics and report calculations | Angular dashboard/reports are narrower, with most calculations sourced from API responses |

## 6. Missing items (HTML has, project does not or lacks visible implementation)

- Dedicated Barcode **Scan Log** page/model/history (`bsc`); barcode lookup exists but is not scan history.
- HTML’s broader barcode actions and generated product/box/carton label printing.
- HTML’s full `Reports` catalogue and its raw/finished stock valuation, movement, damage, production, consumption, wastage, rejection, costing, sales, margin, outstanding, cash/bank, P&L, balance sheet and GST report coverage as one comparable report set. Project reports expose sales/purchase totals and raw/finished stock; finance provides separate statements/trial balance.
- GST Registration, GST Rate, HSN Master and Other GST Entry maintenance screens.
- HTML-style JSON backup restore that overwrites/restores ERP records and its Reset Demo Data action. Project restore validates a manifest only and explicitly does not restore database records.
- The reference itself has a storage-key mismatch (`init()` reads `berp13`; `sv()` writes `berp12`), so saved and restored local data does not survive the next `init()`/page reload as intended.
- Visible Angular implementation of HTML `autoJV`, `priceFor`, `creditChk`, packaging/material negative-stock checks, BOM requirement computation, weighted-average costing, salary/worker earnings, and GST aggregation/set-off. Server-side versions cannot be ruled out.
- HTML’s English/Hindi language switch and complete Hindi labels.
- Voucher reversal action exposed in the project frontend API/page.
- Full HTML print/export set (invoice, challan, picking/packing list, job card, box/carton labels and report-to-print export) is not established in the inspected Angular UI.
- Automatic job-card creation and HTML-specific dashboard/report figures are not evidenced in the Angular client.

## 7. Extra items (project has, not a standalone HTML module/page)

- Login page, authentication flow and route guard (`src\app\pages\login\login.ts`, `src\app\core\security\auth.guard.ts`); HTML contains user/role records but no login route in this reference.
- A standalone **Financial Statements** project page/route. HTML contains financial statements as reports under `rep`/`acc`, rather than a separate top-level module. This is an extra page organization, not necessarily extra accounting capability.
- Project master/schema properties such as branch parent ID, `isSystem`, username/full name/password, system record IDs, movement IDs and other API metadata. These are implementation/schema differences, not confirmed extra user-facing business modules.

## 8. UNVERIFIED items

- SQL Server tables, constraints, stored procedures, API controllers and business rules: no `.cs` or `.sql` source was present in the inspected project workspace. The configured API may be hosted separately.
- Whether API endpoints automatically create the stock movements, journal vouchers, ledger rows, GST postings, worker earnings, packaging consumption and audit entries claimed by the PDF/expected workflow.
- Server-side enforcement for negative stock, credit limits, insufficient BOM material, invoice/dispatch quantity limits, and immutable posted verification.
- Exact database field types, nullability, precision, default values, indexes and relationships.
- PDF claims at implementation-detail level. The PDF describes intended modules/links and should be treated as requirements; where a PDF statement suggests automation, the HTML’s actual function/call behavior is the source of truth. Whether the Angular API reproduces either is not knowable from this frontend alone.
- Live API response shapes, persistence, transaction atomicity, concurrency behavior, authorization by role, and runtime print/export results.
- Whether distinct “delivery-challan” URL is intentionally deprecated; the implementation is under `/dispatch`, but the route itself currently uses a planned placeholder.

## 9. Priority list

### High — business-breaking or material workflow differences

- Scan Log is absent as a project workflow, and the broader barcode scan/inward/outward/billing/packaging/label actions are not matched.
- The project frontend does not expose the HTML credit-check/dealer-pricing behavior or the HTML BOM/material shortage and negative-stock rules. Backend enforcement is **UNVERIFIED**.
- Automatic stock and accounting links (GRN/returns/material issue/QC/sales/receipts/payments/expenses/worker/packaging) cannot be confirmed because the API implementation is not in the project.
- Backup restore in the project does not restore ERP records; it only validates JSON metadata and directs restore through SQL Server/SSMS. HTML restore/reset behavior is materially different.
- The HTML reference itself reads `berp13` but writes/removes `berp12`; its local changes and restore do not persist across reload as intended. This is a confirmed reference defect, not evidence about the project API.
- The dedicated `/delivery-challan` path is a placeholder; users must reach the related implementation via `/dispatch`.

### Medium — operational completeness and reconciliation

- Project GST UI does not maintain GST Registration, GST Rate, HSN or Other GST Entry, and exact GST split/return calculations are not verifiable.
- Reports/dashboard are narrower than HTML, especially operational costing, production, margin, cash/bank book and GST return views.
- Project exposes fewer transactional edit/delete/reverse/print/export actions than the HTML; voucher reversal is not exposed.
- Payroll calculations (attendance-to-salary, piece-rate earnings, advances/payments and pending wages) are not visible in frontend logic.
- Packaging BOM consumption/cost/negative-stock logic and automatic job-card generation are not demonstrated in the project client.

### Low — presentation/schema parity

- Hindi language support and translation of module/form controls are missing from the project UI.
- Master schemas differ in field names, extra properties, status options and default/required metadata; image handling is URL text in the project definition versus an image field in the HTML.
- Standalone Financial Statements and login/authentication are project-specific page additions.
