import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { DealerPrice, SalesService } from '../../core/services/sales.service';

@Component({
  selector:'app-dealer-price-list',
  standalone:true,
  imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],
  templateUrl:'./dealer-price-list.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class DealerPriceListPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  rows:DealerPrice[]=[];
  customers:MasterRow[]=[];
  products:MasterRow[]=[];
  formOpen=false;
  editing:DealerPrice|null=null;
  error='';
  notice='';
  readonly form:FormGroup;

  constructor(fb:FormBuilder,private readonly api:SalesService,private readonly masters:CoreMasterService){
    this.form=fb.nonNullable.group({
      customerId:[0,[Validators.required,Validators.min(1)]],
      productId:[0,[Validators.required,Validators.min(1)]],
      rate:[0,[Validators.required,Validators.min(0)]],
      discountPercent:[0,[Validators.required,Validators.min(0),Validators.max(100)]],
      validFrom:[this.today(),Validators.required],
      validUntil:[this.today(),Validators.required],
      remarks:['',[Validators.maxLength(500)]],
      status:['Active',Validators.required]
    });
  }

  ngOnInit():void{
    this.load();
    this.masters.list('dealer-customer',{searchValue:'',sortColumn:'BusinessName',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.customers=(r.data??[]).filter(x=>x['status']==='Active')
    });
    this.masters.list('finished-product',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.products=(r.data??[]).filter(x=>x['status']==='Active')
    });
  }

  load():void{
    this.api.dealerPrices({searchValue:'',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load dealer prices.'
    });
  }

  openCreate():void{
    this.editing=null;
    this.error='';
    this.form.reset({
      customerId:Number(this.customers[0]?.['id']??0),
      productId:Number(this.products[0]?.['id']??0),
      rate:Number(this.products[0]?.['dealerPrice']??0),
      discountPercent:0,validFrom:this.today(),validUntil:this.today(),remarks:'',status:'Active'
    });
    this.form.controls['customerId'].enable();
    this.form.controls['productId'].enable();
    this.formOpen=true;
  }

  openEdit(row:DealerPrice):void{
    this.editing=row;
    this.error='';
    this.form.reset({
      customerId:row.customerId,productId:row.productId,rate:row.rate,discountPercent:row.discountPercent,
      validFrom:row.validFrom,validUntil:row.validUntil,remarks:row.remarks??'',status:row.status
    });
    this.form.controls['customerId'].disable();
    this.form.controls['productId'].disable();
    this.formOpen=true;
  }

  save():void{
    if(this.form.invalid){this.form.markAllAsTouched();return;}
    const x=this.form.getRawValue();
    if(x.validUntil<x.validFrom){this.error='Validity end cannot be before validity start.';return;}
    const request=this.editing
      ? this.api.updateDealerPrice({id:this.editing.id,rate:Number(x.rate),discountPercent:Number(x.discountPercent),validFrom:x.validFrom,validUntil:x.validUntil,remarks:x.remarks,status:x.status})
      : this.api.createDealerPrice({customerId:Number(x.customerId),productId:Number(x.productId),rate:Number(x.rate),discountPercent:Number(x.discountPercent),validFrom:x.validFrom,validUntil:x.validUntil,remarks:x.remarks,status:x.status});
    request.subscribe({
      next:r=>{this.notice=r.message;this.formOpen=false;this.load();},
      error:e=>this.error=e?.error?.message??'Dealer price could not be saved.'
    });
  }

  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
