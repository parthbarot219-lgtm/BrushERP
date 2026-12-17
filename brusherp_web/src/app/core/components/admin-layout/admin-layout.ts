import { Component } from '@angular/core';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { AuthService } from '../../security/auth.service';
import { LanguageService } from '../../services/language.service';
import { PermissionService } from '../../services/permission.service';
import { moduleKeyForPath } from '../../security/auth.guard';
import { BrandLogoComponent } from '../brand-logo/brand-logo';

interface NavGroup { name: string; icon: string; links: { name: string; path: string }[] }

@Component({
  selector: 'app-admin-layout',
  standalone: true,
  imports: [RouterLink, RouterLinkActive, RouterOutlet, BrandLogoComponent],
  templateUrl: './admin-layout.html',
  styleUrl: './admin-layout.scss'
})
export class AdminLayout {
  readonly groups: NavGroup[] = [
    { name: 'Overview', icon: '▦', links: [{ name: 'Dashboard', path: '/dashboard' }] },
    { name: 'Masters', icon: '◇', links: [
      { name: 'Company & Branch', path: '/company-branch' }, { name: 'Raw Material Master', path: '/raw-material-master' },
      { name: 'Raw Material Categories', path: '/raw-material-categories' }, { name: 'Raw Material Subcategories', path: '/raw-material-subcategories' },
      { name: 'Finished Product Master', path: '/finished-product-master' }, { name: 'Suppliers', path: '/suppliers' },
      { name: 'Final Product Categories', path: '/final-product-categories' }, { name: 'Final Product Subcategories', path: '/final-product-subcategories' },
      { name: 'Dealers & Customers', path: '/dealers-customers' }, { name: 'Workers', path: '/workers' },
      { name: 'Chart of Accounts', path: '/chart-of-accounts' }
    ] },
    { name: 'Inventory', icon: '▤', links: [
      { name: 'Raw Material Stock', path: '/raw-material-stock' }, { name: 'Physical Verification', path: '/physical-verification' },
      { name: 'Finished Goods', path: '/finished-goods' }, { name: 'Barcodes', path: '/barcodes' },
      { name: 'Barcode Management', path: '/barcode-management' }
    ] },
    { name: 'Purchases', icon: '⇩', links: [
      { name: 'Purchase Requisition', path: '/purchase-requisition' }, { name: 'Purchase Orders', path: '/purchase' },
      { name: 'GRN & Quality Check', path: '/grn' }, { name: 'Purchase Invoices', path: '/purchase-invoice' },
      { name: 'Purchase Returns', path: '/purchase-return' }, { name: 'Supplier Payments', path: '/supplier-payment' }
    ] },
    { name: 'Manufacturing', icon: '⚙', links: [
      { name: 'Bill of Materials', path: '/bom' }, { name: 'Production Orders', path: '/production' },
      { name: 'Job Cards', path: '/job-cards' }, { name: 'Material Issue', path: '/material-issue' },
      { name: 'Production Entry', path: '/production-entry' }, { name: 'Quality Control', path: '/quality-control' },
      { name: 'Quality Checkpoints', path: '/quality-checkpoint' }, { name: 'Rework', path: '/rework' }
    ] },
    { name: 'Packaging', icon: '▣', links: [
      { name: 'Packaging Configuration', path: '/packaging-configuration' }, { name: 'Packaging BOM', path: '/packaging-bom' },
      { name: 'Packing Entry', path: '/packing-entry' }
    ] },
    { name: 'Workforce', icon: '♧', links: [
      { name: 'Attendance', path: '/attendance' }, { name: 'Worker Payments', path: '/worker-payments' }
    ] },
    { name: 'Sales', icon: '↗', links: [
      { name: 'Quotations', path: '/sales-quotation' }, { name: 'Sales Orders', path: '/sales-order' },
      { name: 'Sales Invoices', path: '/sales-invoice' }, { name: 'POS Billing', path: '/pos-billing' }, { name: 'Delivery & Dispatch', path: '/dispatch' },
      { name: 'Receipts', path: '/receipt' }, { name: 'Sales Returns', path: '/sales-return' },
      { name: 'Dealer Price List', path: '/dealer-price-list' }, { name: 'Payment Follow-up', path: '/payment-follow-up' },
      { name: 'Dealer Portal', path: '/dealer-portal' }
    ] },
    { name: 'Finance & Reports', icon: '₹', links: [
      { name: 'Vouchers & Ledgers', path: '/vouchers' }, { name: 'Trial Balance', path: '/trial-balance' }, { name: 'Cash Book', path: '/cash-book' }, { name: 'Bank Book', path: '/bank-book' }, { name: 'Financial Statements', path: '/financial-statements' }, { name: 'GST', path: '/gst' }, { name: 'GST Maintenance', path: '/gst-maintenance' },
      { name: 'Expenses', path: '/expenses' }, { name: 'Reports', path: '/reports' },
      { name: 'Users & Roles', path: '/users-roles' }, { name: 'Notifications', path: '/notifications' }, { name: 'Backup & Audit', path: '/backup-audit' }
    ] }
  ];

  constructor(readonly auth: AuthService,readonly language:LanguageService,readonly permissions:PermissionService){this.permissions.load().subscribe();}
  label(text:string):string{return this.language.translate(text);}
  visibleLinks(group:NavGroup){return group.links.filter(link=>this.permissions.canView(moduleKeyForPath(link.path))); }
  visibleGroup(group:NavGroup){return this.visibleLinks(group).length>0;}
}
