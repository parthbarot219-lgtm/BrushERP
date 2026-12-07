import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { RouterLink } from '@angular/router';
import { finalize } from 'rxjs';
import { CurrencyPipe, DecimalPipe } from '@angular/common';
import { RawMaterialService } from '../../core/services/raw-material.service';
import { SalesService } from '../../core/services/sales.service';
import { PurchasingService } from '../../core/services/purchasing.service';
import { ManufacturingService } from '../../core/services/manufacturing.service';
import { InventoryService } from '../../core/services/inventory.service';
import { FinanceService } from '../../core/services/finance.service';
import { PermissionService } from '../../core/services/permission.service';

@Component({ selector: 'app-dashboard', standalone: true, imports: [RouterLink,CurrencyPipe,DecimalPipe], templateUrl: './dashboard.html', styleUrl: './dashboard.scss' })
export class DashboardPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  rawMaterials = 0; inactiveMaterials = 0; lowStock = 0; lowFinished = 0; todaySales = 0; monthSales = 0;
  rawValue = 0; finishedStock = 0; pendingPurchase = 0; pendingProduction = 0; pendingDispatch = 0;
  dealerOutstanding = 0; supplierOutstanding = 0; expenses = 0; grossProfit = 0; netProfit = 0; cashBank = 0;
  loading = true;
  constructor(
    private readonly materials: RawMaterialService,
    private readonly sales: SalesService,
    private readonly purchasing: PurchasingService,
    private readonly manufacturing: ManufacturingService,
    private readonly inventory: InventoryService,
    private readonly finance: FinanceService,
    readonly permissions:PermissionService
  ) {}
  ngOnInit(): void {
    if(this.permissions.canView('raw-material-master'))this.materials.list({ searchValue: '', sortColumn: 'Name', sortDirection: 'ASC', pageSize: 200, pageNo: 1 }).pipe(finalize(() => { this.loading = false; })).subscribe({
      next: response => { const rows = response.data ?? []; this.rawMaterials = response.totalRecord; this.inactiveMaterials = rows.filter(row => row.status === 'Inactive').length; this.lowStock = rows.filter(row => row.openingStock < row.minimumStock).length; },
      error: () => {}
    });else this.loading=false;
    const req={searchValue:'',pageSize:200,pageNo:1};
    const today=this.today();
    if(this.permissions.canView('sales-invoice'))this.sales.invoices(req).subscribe(r=>{
      const rows=r.data??[];this.todaySales=rows.filter(x=>x.invoiceDate===today).reduce((s,x)=>s+x.invoiceTotal,0);
      this.monthSales=rows.filter(x=>x.invoiceDate.startsWith(today.slice(0,7))).reduce((s,x)=>s+x.invoiceTotal,0);
      this.dealerOutstanding=rows.reduce((s,x)=>s+x.balanceAmount,0);
      this.pendingDispatch=rows.reduce((s,x)=>s+(x.paymentStatus==='Paid'?0:1),0);
    });
    if(this.permissions.canView('purchase-invoice'))this.purchasing.invoices(req).subscribe(r=>{const rows=r.data??[];this.supplierOutstanding=rows.reduce((s,x)=>s+x.balance,0);});
    if(this.permissions.canView('purchase'))this.purchasing.orders(req).subscribe(r=>{this.pendingPurchase=(r.data??[]).filter(x=>x.status==='Draft'||x.status==='Approved').length;});
    if(this.permissions.canView('production'))this.manufacturing.productionOrders(req).subscribe(r=>{this.pendingProduction=(r.data??[]).filter(x=>x.status==='Draft'||x.status==='Material Pending'||x.status==='Ready for Production').length;});
    if(this.permissions.canView('raw-material-stock'))this.inventory.rawStock(req).subscribe(r=>{const rows=r.data??[];this.lowStock=rows.filter(x=>x.onHandQuantity<x.minimumStock).length;});
    if(this.permissions.canView('finished-goods'))this.inventory.finishedGoodsStock(req).subscribe(r=>{const rows=r.data??[];this.lowFinished=rows.filter(x=>(x.availableQuantity??0)<x.minimumStock).length;this.finishedStock=rows.reduce((s,x)=>s+(x.onHandQuantity??0),0);});
    if(this.permissions.canView('expenses'))this.finance.expenses(req).subscribe(r=>{this.expenses=(r.data??[]).reduce((s,x)=>s+x.amount,0);});
    if(this.permissions.canView('financial-statements'))this.finance.financialStatements({...req,reportType:'ProfitLoss',fromDate:null,toDate:null}).subscribe(r=>{this.grossProfit=r.data?.totals?.income??0;this.netProfit=r.data?.totals?.netProfit??0;});
    if(this.permissions.canView('cash-book')||this.permissions.canView('bank-book'))this.finance.trialBalance({...req,fromDate:null,toDate:null,accountGroup:'Assets'}).subscribe(r=>{this.cashBank=(r.data?.entries??[]).filter(x=>/cash|bank/i.test(x.name)).reduce((s,x)=>s+x.closingDebit-x.closingCredit,0);});
  }
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
