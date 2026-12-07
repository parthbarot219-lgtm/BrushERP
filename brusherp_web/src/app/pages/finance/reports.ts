import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule } from '@angular/forms';
import { SalesInvoice, SalesService } from '../../core/services/sales.service';
import { PurchaseInvoice, PurchasingService } from '../../core/services/purchasing.service';
import { InventoryService, StockRow } from '../../core/services/inventory.service';
import { ManufacturingService, ProductionEntry, QualityInspection } from '../../core/services/manufacturing.service';

@Component({
  selector:'app-reports',
  standalone:true,
  imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],
  templateUrl:'./reports.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class ReportsPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  sales:SalesInvoice[]=[];
  purchases:PurchaseInvoice[]=[];
  rawStock:StockRow[]=[];
  finishedStock:StockRow[]=[];
  production:ProductionEntry[]=[];
  quality:QualityInspection[]=[];
  selectedFamily='Sales';
  error='';
  readonly form:FormGroup;

  constructor(
    fb:FormBuilder,
    private readonly salesApi:SalesService,
    private readonly purchaseApi:PurchasingService,
    private readonly inventoryApi:InventoryService,
    private readonly manufacturingApi:ManufacturingService
  ){
    this.form=fb.nonNullable.group({fromDate:[''],toDate:['']});
  }

  ngOnInit():void{this.load();}

  load():void{
    const request={searchValue:'',pageSize:200,pageNo:1};
    this.salesApi.invoices(request).subscribe({next:r=>this.sales=r.data??[],error:e=>this.error=e?.error?.message??'Could not load sales.'});
    this.purchaseApi.invoices(request).subscribe({next:r=>this.purchases=r.data??[],error:e=>this.error=e?.error?.message??'Could not load purchases.'});
    this.inventoryApi.rawStock(request).subscribe({next:r=>this.rawStock=r.data??[],error:e=>this.error=e?.error?.message??'Could not load raw stock.'});
    this.inventoryApi.finishedGoodsStock(request).subscribe({next:r=>this.finishedStock=r.data??[],error:e=>this.error=e?.error?.message??'Could not load finished stock.'});
    this.manufacturingApi.productionEntries(request).subscribe({next:r=>this.production=r.data??[]});
    this.manufacturingApi.qualityInspections(request).subscribe({next:r=>this.quality=r.data??[]});
  }

  filteredSales():SalesInvoice[]{
    const x=this.form.getRawValue();
    return this.sales.filter(r=>(!x.fromDate||r.invoiceDate>=x.fromDate)&&(!x.toDate||r.invoiceDate<=x.toDate));
  }
  filteredPurchases():PurchaseInvoice[]{
    const x=this.form.getRawValue();
    return this.purchases.filter(r=>(!x.fromDate||r.invoiceDate>=x.fromDate)&&(!x.toDate||r.invoiceDate<=x.toDate));
  }
  salesTotal():number{return this.filteredSales().reduce((sum,r)=>sum+r.invoiceTotal,0);}
  purchaseTotal():number{return this.filteredPurchases().reduce((sum,r)=>sum+r.totalAmount,0);}
  salesPaid():number{return this.filteredSales().reduce((sum,r)=>sum+r.paidAmount,0);}
  salesBalance():number{return this.filteredSales().reduce((sum,r)=>sum+r.balanceAmount,0);}
  lowRawCount():number{return this.rawStock.filter(r=>r.onHandQuantity<r.minimumStock).length;}
  lowFinishedCount():number{return this.finishedStock.filter(r=>(r.availableQuantity??0)<r.minimumStock).length;}

  exportSalesCsv():void{
    const rows=this.filteredSales();
    this.downloadCsv('sales-report.csv',['Invoice','Date','Customer','Product','Quantity','Taxable','GST','Total','Paid','Balance'],
      rows.map(r=>[r.invoiceNumber,r.invoiceDate,r.customerName,r.productName,r.quantity,r.taxableValue,r.totalTax,r.invoiceTotal,r.paidAmount,r.balanceAmount]));
  }
  exportPurchaseCsv():void{
    const rows=this.filteredPurchases();
    this.downloadCsv('purchase-report.csv',['Invoice','Date','Supplier','Billed qty','Taxable','GST','Total','Paid','Balance'],
      rows.map(r=>[r.invoiceNumber,r.invoiceDate,r.supplierName,r.billedQuantity,r.taxableAmount,r.taxAmount,r.totalAmount,r.paidAmount,r.balance]));
  }
  exportStockCsv():void{
    this.downloadCsv('stock-valuation-report.csv',['Type','Code','Name','On hand','Reserved','Available','Damaged','Minimum'],
      [
        ...this.rawStock.map(r=>['Raw',r.code,r.name,r.onHandQuantity,'',r.onHandQuantity,r.damagedQuantity,r.minimumStock]),
        ...this.finishedStock.map(r=>['Finished',r.code,r.name,r.onHandQuantity,r.reservedQuantity??0,r.availableQuantity??0,r.damagedQuantity,r.minimumStock])
      ]);
  }
  exportProductionCsv():void{
    this.downloadCsv('production-report.csv',['Production order','Date','Product','Produced','Accepted','Wastage','Labour','Worker'],
      this.production.map(r=>[r.productionOrderId,r.entryDate,r.productName,r.producedQuantity,r.acceptedQuantity,r.wastageQuantity,r.labourCharges,r.workerName??'']));
  }
  exportQualityCsv():void{
    this.downloadCsv('quality-rejection-report.csv',['Production order','Date','Inspector','Inspected','Passed','Rework','Rejected'],
      this.quality.map(r=>[r.productionOrderId,r.inspectionDate,r.inspector,r.inspectedQuantity,r.passedQuantity,r.reworkQuantity,r.rejectedQuantity]));
  }
  print():void{window.print();}

  private downloadCsv(fileName:string,headers:string[],rows:(string|number|null|undefined)[][]):void{
    const escape=(value:unknown)=>`"${String(value??'').replaceAll('"','""')}"`;
    const csv=[headers.map(escape).join(','),...rows.map(row=>row.map(escape).join(','))].join('\r\n');
    const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));
    const anchor=document.createElement('a');anchor.href=url;anchor.download=fileName;anchor.click();URL.revokeObjectURL(url);
  }
}
