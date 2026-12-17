import { Routes } from '@angular/router';
import { authGuard } from './core/security/auth.guard';
import { AdminLayout } from './core/components/admin-layout/admin-layout';
import { DashboardPage } from './pages/dashboard/dashboard';
import { CoreMasterPage } from './pages/core-master/core-master';
import { LoginPage } from './pages/login/login';
import { PlaceholderPage } from './pages/placeholder/placeholder';
import { RawMaterialMasterPage } from './pages/raw-material-master/raw-material-master';

const plannedModules: Array<[string, string]> = [
  ['purchase-requisition','Purchase Requisition'], ['purchase','Purchase Orders'], ['grn','GRN & Quality Check'],
  ['purchase-invoice','Purchase Invoices'], ['purchase-return','Purchase Returns'], ['supplier-payment','Supplier Payments'],
  ['bom','Bill of Materials'], ['production','Production Orders'], ['job-cards','Job Cards'], ['material-issue','Material Issue'],
  ['production-entry','Production Entry'],   ['quality-control','Quality Control'], ['rework','Rework'],
  ['packaging-configuration','Packaging Configuration'], ['packaging-bom','Packaging BOM'], ['packing-entry','Packing Entry'],
  ['sales-quotation','Sales Quotations'], ['sales-order','Sales Orders'],
  ['sales-invoice','Sales Invoices / POS'], ['delivery-challan','Delivery Challan'], ['dispatch','Dispatch'], ['receipt','Receipts'],
  ['sales-return','Sales Returns'],
  ['vouchers','Accounting Vouchers'], ['ledger','Party Ledgers'], ['gst','GST'], ['expenses','Expenses'],
  ['trial-balance','Trial Balance']
];
export const routes: Routes = [
  { path: 'login', component: LoginPage },
  { path: '', component: AdminLayout, canActivate: [authGuard], children: [
    { path: '', pathMatch: 'full', redirectTo: 'dashboard' }, { path: 'dashboard', component: DashboardPage, data:{module:'dashboard'} },
    { path: 'raw-material-master', component: RawMaterialMasterPage },
    { path: 'raw-material-categories', component: CoreMasterPage, data: { entity: 'raw-material-category', module: 'raw-material-master' } },
    { path: 'raw-material-subcategories', component: CoreMasterPage, data: { entity: 'raw-material-subcategory', module: 'raw-material-master' } },
    { path: 'raw-material-stock', loadComponent: () => import('./pages/inventory/raw-material-stock').then(m => m.RawMaterialStockPage), data:{module:'raw-material-stock'} },
    { path: 'physical-verification', loadComponent: () => import('./pages/inventory/physical-verification').then(m => m.PhysicalVerificationPage) },
    { path: 'finished-goods', loadComponent: () => import('./pages/inventory/finished-goods').then(m => m.FinishedGoodsPage) },
    { path: 'barcodes', loadComponent: () => import('./pages/inventory/barcode-lookup').then(m => m.BarcodeLookupPage) },
    { path: 'barcode-management', loadComponent: () => import('./pages/inventory/barcode-management').then(m => m.BarcodeManagementPage) },
    { path: 'barcode-scan-log', redirectTo: 'barcode-management', pathMatch:'full' },
    { path: 'company-branch', component: CoreMasterPage, data: { entity: 'company-branch' } },
    { path: 'finished-product-master', component: CoreMasterPage, data: { entity: 'finished-product' } },
    { path: 'final-product-categories', component: CoreMasterPage, data: { entity: 'final-product-category', module: 'finished-product-master' } },
    { path: 'final-product-subcategories', component: CoreMasterPage, data: { entity: 'final-product-subcategory', module: 'finished-product-master' } },
    { path: 'suppliers', component: CoreMasterPage, data: { entity: 'supplier' } },
    { path: 'dealers-customers', component: CoreMasterPage, data: { entity: 'dealer-customer' } },
    { path: 'workers', component: CoreMasterPage, data: { entity: 'worker' } },
    { path: 'chart-of-accounts', component: CoreMasterPage, data: { entity: 'chart-of-account' } },
    { path: 'users-roles', component: CoreMasterPage, data: { entity: 'app-user' } },
    { path: 'bom', loadComponent: () => import('./pages/manufacturing/bom').then(m => m.BomPage) },
    { path: 'production', loadComponent: () => import('./pages/manufacturing/production').then(m => m.ProductionPage) },
    { path: 'job-cards', loadComponent: () => import('./pages/manufacturing/job-cards').then(m => m.JobCardsPage) },
    { path: 'packaging-configuration', loadComponent: () => import('./pages/manufacturing/packaging').then(m => m.PackagingPage) },
    { path: 'packaging-bom', loadComponent: () => import('./pages/manufacturing/packaging').then(m => m.PackagingPage) },
    { path: 'packing-entry', loadComponent: () => import('./pages/manufacturing/packaging').then(m => m.PackagingPage) },
    { path: 'sales-quotation', loadComponent: () => import('./pages/sales/sales').then(m => m.SalesPage) },
    { path: 'sales-order', loadComponent: () => import('./pages/sales/sales').then(m => m.SalesPage) },
    { path: 'sales-invoice', loadComponent: () => import('./pages/sales/invoices').then(m => m.SalesInvoicePage) },
    { path: 'pos-billing', loadComponent: () => import('./pages/sales/pos-billing').then(m => m.PosBillingPage) },
    { path: 'dealer-portal', loadComponent: () => import('./pages/sales/dealer-portal').then(m => m.DealerPortalPage) },
    { path: 'receipt', loadComponent: () => import('./pages/sales/receipts').then(m => m.SalesReceiptPage) },
    { path: 'dispatch', loadComponent: () => import('./pages/sales/dispatch').then(m => m.DeliveryChallanPage) },
    { path: 'delivery-challan', redirectTo: 'dispatch', pathMatch:'full' },
    { path: 'sales-return', loadComponent: () => import('./pages/sales/sales-return').then(m => m.SalesReturnPage) },
    { path: 'dealer-price-list', loadComponent: () => import('./pages/sales/dealer-price-list').then(m => m.DealerPriceListPage) },
    { path: 'payment-follow-up', loadComponent: () => import('./pages/sales/payment-follow-up').then(m => m.PaymentFollowUpPage) },
    { path: 'vouchers', loadComponent: () => import('./pages/finance/finance').then(m => m.FinancePage) },
    { path: 'ledger', loadComponent: () => import('./pages/finance/finance').then(m => m.FinancePage) },
    { path: 'expenses', loadComponent: () => import('./pages/finance/expenses').then(m => m.ExpensesPage) },
    { path: 'notifications', loadComponent: () => import('./pages/finance/notifications').then(m => m.NotificationsPage) },
    { path: 'backup-audit', loadComponent: () => import('./pages/finance/backup-audit').then(m => m.BackupAuditPage) },
    { path: 'reports', loadComponent: () => import('./pages/finance/reports').then(m => m.ReportsPage) },
    { path: 'cash-book', loadComponent: () => import('./pages/finance/cash-bank').then(m => m.CashBankPage) },
    { path: 'bank-book', loadComponent: () => import('./pages/finance/cash-bank').then(m => m.CashBankPage) },
    { path: 'attendance', loadComponent: () => import('./pages/finance/workforce').then(m => m.WorkforcePage) },
    { path: 'worker-payments', loadComponent: () => import('./pages/finance/workforce').then(m => m.WorkforcePage) },
    { path: 'gst', loadComponent: () => import('./pages/finance/gst').then(m => m.GstReportPage) },
    { path: 'gst-maintenance', loadComponent: () => import('./pages/finance/gst-maintenance').then(m => m.GstMaintenancePage) },
    { path: 'trial-balance', loadComponent: () => import('./pages/finance/trial-balance').then(m => m.TrialBalancePage) },
    { path: 'financial-statements', loadComponent: () => import('./pages/finance/financial-statements').then(m => m.FinancialStatementsPage) },
    { path: 'material-issue', loadComponent: () => import('./pages/manufacturing/material-issue').then(m => m.MaterialIssuePage) },
    { path: 'production-entry', loadComponent: () => import('./pages/manufacturing/production-activity').then(m => m.ProductionActivityPage) },
    { path: 'quality-control', loadComponent: () => import('./pages/manufacturing/production-activity').then(m => m.ProductionActivityPage) },
    { path: 'quality-checkpoint', loadComponent: () => import('./pages/manufacturing/quality-checkpoints').then(m => m.QualityCheckpointsPage) },
    { path: 'rework', loadComponent: () => import('./pages/manufacturing/production-activity').then(m => m.ProductionActivityPage) },
    { path: 'purchase-requisition', loadComponent: () => import('./pages/purchasing/purchasing').then(m => m.PurchasingPage) }, { path: 'purchase', loadComponent: () => import('./pages/purchasing/purchasing').then(m => m.PurchasingPage) },
    { path: 'grn', loadComponent: () => import('./pages/purchasing/grn').then(m => m.PurchaseGRNPage) },
    { path: 'purchase-invoice', loadComponent: () => import('./pages/purchasing/purchase-finance').then(m => m.PurchaseFinancePage) }, { path: 'supplier-payment', loadComponent: () => import('./pages/purchasing/purchase-finance').then(m => m.PurchaseFinancePage) },
    { path: 'purchase-return', loadComponent: () => import('./pages/purchasing/purchase-return').then(m => m.PurchaseReturnPage) },
    ...plannedModules.filter(([path])=>!['purchase-requisition','purchase','grn','purchase-invoice','supplier-payment','purchase-return','bom','production','job-cards','material-issue','production-entry','quality-control','rework','packaging-configuration','packaging-bom','packing-entry','sales-quotation','sales-order','sales-invoice','receipt','dispatch','sales-return','vouchers','ledger','expenses','gst','trial-balance'].includes(path)).map(([path, title]) => ({ path, component: PlaceholderPage, data: { title } }))
  ] },
  { path: '**', redirectTo: 'dashboard' }
];
