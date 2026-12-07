import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { DeliveryChallan, SalesReturn, SalesService } from '../../core/services/sales.service';

@Component({selector:'app-sales-return',standalone:true,imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],templateUrl:'./sales-return.html',styleUrl:'../inventory/inventory-pages.scss'})
export class SalesReturnPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows:SalesReturn[]=[];challans:DeliveryChallan[]=[];error='';notice='';formOpen=false;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:SalesService){this.form=fb.nonNullable.group({returnDate:[this.today(),Validators.required],deliveryChallanId:[0,[Validators.required,Validators.min(1)]],quantity:[1,[Validators.required,Validators.min(0.001)]],condition:['Good',Validators.required],reason:['Quality',Validators.required],remarks:['']});}
 ngOnInit():void{this.load();}
 load():void{const req={searchValue:'',pageSize:200,pageNo:1};this.api.salesReturns(req).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load sales returns.'});this.api.deliveryChallans(req).subscribe({next:r=>this.challans=r.data??[],error:e=>this.error=e?.error?.message??'Could not load delivery challans.'});}
 open():void{this.formOpen=true;this.error='';const d=this.returnableChallans()[0];this.form.reset({returnDate:this.today(),deliveryChallanId:d?.id??0,quantity:Math.min(1,this.remaining(d)),condition:'Good',reason:'Quality',remarks:''});}
 returnableChallans():DeliveryChallan[]{return this.challans.filter(d=>this.remaining(d)>0);}
 remaining(d:DeliveryChallan|undefined):number{return d?Math.max(0,d.quantity-this.rows.filter(r=>r.deliveryChallanId===d.id).reduce((sum,r)=>sum+r.quantity,0)):0;}
 selected():DeliveryChallan|undefined{return this.challans.find(d=>d.id===Number(this.form.controls['deliveryChallanId'].value));}
 challanChanged():void{const d=this.selected();this.form.controls['quantity'].setValue(Math.min(Number(this.form.controls['quantity'].value||1),this.remaining(d)));}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue(),d=this.selected();if(!d||Number(x.quantity)>this.remaining(d)){this.error='Return quantity exceeds the challan’s unreturned quantity.';return;}this.api.createSalesReturn({returnDate:x.returnDate,deliveryChallanId:d.id,quantity:Number(x.quantity),condition:x.condition,reason:x.reason,remarks:x.remarks}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Sales return could not be posted.'});}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
