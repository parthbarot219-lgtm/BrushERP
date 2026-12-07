import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { DealerPrice, SalesService } from '../../core/services/sales.service';

@Component({
  selector:'app-dealer-portal',
  standalone:true,
  imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],
  templateUrl:'./dealer-portal.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class DealerPortalPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  customers:MasterRow[]=[];
  prices:DealerPrice[]=[];
  selectedCustomerId=0;
  error='';
  notice='';
  readonly form:FormGroup;

  constructor(fb:FormBuilder,private readonly api:SalesService,private readonly masters:CoreMasterService){
    this.form=fb.nonNullable.group({
      quantity:[1,[Validators.required,Validators.min(0.001)]],
      deliveryDate:[this.today(),Validators.required],
      remarks:['',[Validators.maxLength(500)]]
    });
  }

  ngOnInit():void{
    this.masters.list('dealer-customer',{searchValue:'',sortColumn:'BusinessName',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({
      next:r=>{this.customers=(r.data??[]).filter(x=>x['status']==='Active');if(this.customers.length)this.selectCustomer(Number(this.customers[0]['id']));}
    });
  }

  selectCustomer(customerId:number):void{
    this.selectedCustomerId=customerId;
    this.error='';this.notice='';
    this.api.dealerPrices({searchValue:'',pageSize:200,pageNo:1}).subscribe({
      next:r=>{const today=this.today();this.prices=(r.data??[]).filter(p=>p.customerId===customerId&&p.status==='Active'&&p.validFrom<=today&&p.validUntil>=today);}
    });
  }

  placeOrder(price:DealerPrice):void{
    if(this.form.invalid){this.form.markAllAsTouched();return;}
    const x=this.form.getRawValue();
    this.api.createOrder({
      orderDate:this.today(),customerId:this.selectedCustomerId,productId:price.productId,
      quantity:Number(x.quantity),rate:price.rate,discountPercent:price.discountPercent,
      deliveryDate:x.deliveryDate,remarks:x.remarks||`Dealer portal order · ${price.productName}`
    }).subscribe({
      next:r=>{this.notice=r.message;},
      error:e=>this.error=e?.error?.message??'Dealer order could not be created.'
    });
  }

  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
