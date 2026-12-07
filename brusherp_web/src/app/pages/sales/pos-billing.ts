import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { InventoryService, StockRow } from '../../core/services/inventory.service';
import { SalesService } from '../../core/services/sales.service';

@Component({
  selector:'app-pos-billing',
  standalone:true,
  imports:[CurrencyPipe,DecimalPipe,ReactiveFormsModule],
  templateUrl:'./pos-billing.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class PosBillingPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  branches:MasterRow[]=[];customers:MasterRow[]=[];products:MasterRow[]=[];accounts:MasterRow[]=[];stocks:StockRow[]=[];
  error='';notice='';readonly form:FormGroup;

  constructor(fb:FormBuilder,private readonly api:SalesService,private readonly masters:CoreMasterService,private readonly inventory:InventoryService){
    this.form=fb.nonNullable.group({
      invoiceDate:[this.today(),Validators.required],barcode:[''],branchId:[0,[Validators.required,Validators.min(1)]],
      customerId:[0,[Validators.required,Validators.min(1)]],productId:[0,[Validators.required,Validators.min(1)]],
      quantity:[1,[Validators.required,Validators.min(0.001)]],rate:[0,[Validators.required,Validators.min(0)]],
      discountPercent:[0,[Validators.required,Validators.min(0),Validators.max(100)]],
      paymentMode:['Cash',Validators.required],paidAmount:[0,[Validators.required,Validators.min(0)]],
      paymentAccountId:[0],receivableAccountId:[0,[Validators.required,Validators.min(1)]],
      salesAccountId:[0,[Validators.required,Validators.min(1)]],taxAccountId:[0,[Validators.required,Validators.min(1)]],
      reference:['',[Validators.maxLength(120)]],remarks:['',[Validators.maxLength(500)]]
    });
  }

  ngOnInit():void{
    this.masters.list('company-branch',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>{this.branches=(r.data??[]).filter(x=>x['status']==='Active');if(!this.form.controls['branchId'].value)this.form.controls['branchId'].setValue(Number(this.branches[0]?.['id']??0));}});
    this.masters.list('dealer-customer',{searchValue:'',sortColumn:'BusinessName',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>{this.customers=(r.data??[]).filter(x=>x['status']==='Active');if(!this.form.controls['customerId'].value)this.form.controls['customerId'].setValue(Number(this.customers[0]?.['id']??0));}});
    this.masters.list('finished-product',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>{this.products=(r.data??[]).filter(x=>x['status']==='Active');if(!this.form.controls['productId'].value){this.form.controls['productId'].setValue(Number(this.products[0]?.['id']??0));this.productChanged();}}});
    this.masters.list('chart-of-account',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>{this.accounts=(r.data??[]).filter(x=>x['status']==='Active'&&!x['isDeleted']);this.setDefaultAccounts();}});
    this.loadStock();
  }

  private setDefaultAccounts():void{
    this.form.patchValue({
      branchId:Number(this.branches[0]?.['id']??0),customerId:Number(this.customers[0]?.['id']??0),
      paymentAccountId:Number(this.assetAccounts()[0]?.['id']??0),
      receivableAccountId:Number(this.receivableAccounts()[0]?.['id']??0),
      salesAccountId:Number(this.salesAccounts()[0]?.['id']??0),
      taxAccountId:Number(this.taxAccounts()[0]?.['id']??0)
    });
  }

  loadStock():void{this.inventory.finishedGoodsStock({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>this.stocks=r.data??[]});}
  assetAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Assets');}
  receivableAccounts():MasterRow[]{return this.assetAccounts().filter(a=>String(a['name']??'').toLowerCase().includes('receivable')); }
  salesAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Income');}
  taxAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Liabilities');}
  stockFor(productId:unknown):number{return this.stocks.find(s=>s.productId===Number(productId))?.availableQuantity??0;}

  productChanged():void{
    const product=this.products.find(p=>Number(p['id'])===Number(this.form.controls['productId'].value));
    if(product){
      this.form.controls['rate'].setValue(Number(product['standardPrice']??0));
      this.form.controls['barcode'].setValue(String(product['barcode']??''));
    }
    this.resolvePrice();
  }

  resolvePrice():void{
    const customerId=Number(this.form.controls['customerId'].value);
    const productId=Number(this.form.controls['productId'].value);
    if(!customerId||!productId)return;
    this.api.resolvePrice({customerId,productId,priceDate:String(this.form.controls['invoiceDate'].value)}).subscribe({
      next:r=>{if(r.data?.rate!=null)this.form.controls['rate'].setValue(r.data.rate);}
    });
  }

  lookupBarcode():void{
    const barcode=String(this.form.controls['barcode'].value??'').trim();
    if(!barcode){this.error='Enter or scan a barcode.';return;}
    this.error='';
    this.inventory.findBarcode(barcode).subscribe({
      next:r=>{
        const stock=r.data;
        if(stock?.productId){
          this.form.controls['productId'].setValue(stock.productId);
          this.productChanged();
        }
        this.inventory.createBarcodeScanLog({scanDate:this.today(),productId:stock?.productId??null,barcode,action:'Sales billing',quantity:Number(this.form.controls['quantity'].value||0),reference:null}).subscribe();
      },
      error:e=>this.error=e?.error?.message??'Barcode lookup failed.'
    });
  }

  totalEstimate():number{
    const x=this.form.getRawValue();
    const subtotal=Number(x.quantity)*Number(x.rate);
    const taxable=subtotal-(subtotal*Number(x.discountPercent)/100);
    const product=this.products.find(p=>Number(p['id'])===Number(x.productId));
    const tax=taxable*Number(product?.['gstPercent']??0)/100;
    return taxable+tax;
  }

  save():void{
    if(this.form.invalid){this.form.markAllAsTouched();return;}
    const x=this.form.getRawValue();
    if(Number(x.paidAmount)>this.totalEstimate()){this.error='Paid amount cannot exceed the POS invoice total.';return;}
    if(Number(x.paidAmount)>0&&!Number(x.paymentAccountId)){this.error='Select a payment account for paid POS sales.';return;}
    this.api.posSale({
      invoiceDate:x.invoiceDate,branchId:Number(x.branchId),customerId:Number(x.customerId),
      productId:Number(x.productId),quantity:Number(x.quantity),rate:Number(x.rate),discountPercent:Number(x.discountPercent),
      barcode:x.barcode,paymentMode:x.paymentMode,paidAmount:Number(x.paidAmount),
      paymentAccountId:Number(x.paymentAccountId)||null,
      receivableAccountId:Number(x.receivableAccountId),salesAccountId:Number(x.salesAccountId),taxAccountId:Number(x.taxAccountId),
      reference:x.reference,remarks:x.remarks
    }).subscribe({
      next:r=>{this.notice=r.message;this.loadStock();},
      error:e=>this.error=e?.error?.message??'POS sale could not be posted.'
    });
  }

  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
