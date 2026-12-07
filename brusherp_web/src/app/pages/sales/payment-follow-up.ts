import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { PaymentFollowUp, SalesService } from '../../core/services/sales.service';

@Component({
  selector:'app-payment-follow-up',
  standalone:true,
  imports:[CurrencyPipe,DatePipe,ReactiveFormsModule],
  templateUrl:'./payment-follow-up.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class PaymentFollowUpPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  rows:PaymentFollowUp[]=[];
  customers:MasterRow[]=[];
  formOpen=false;
  editing:PaymentFollowUp|null=null;
  error='';
  notice='';
  readonly form:FormGroup;

  constructor(fb:FormBuilder,private readonly api:SalesService,private readonly masters:CoreMasterService){
    this.form=fb.nonNullable.group({
      customerId:[0,[Validators.required,Validators.min(1)]],
      followUpDate:[this.today(),Validators.required],
      promisedDate:[this.today(),Validators.required],
      promisedAmount:[0,[Validators.required,Validators.min(0)]],
      note:['',[Validators.maxLength(500)]],
      status:['Open',Validators.required]
    });
  }

  ngOnInit():void{
    this.load();
    this.masters.list('dealer-customer',{searchValue:'',sortColumn:'BusinessName',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.customers=(r.data??[]).filter(x=>x['status']==='Active')
    });
  }

  load():void{
    this.api.paymentFollowUps({searchValue:'',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load payment follow-ups.'
    });
  }

  openCreate():void{
    this.editing=null;this.error='';
    this.form.reset({customerId:Number(this.customers[0]?.['id']??0),followUpDate:this.today(),promisedDate:this.today(),promisedAmount:0,note:'',status:'Open'});
    this.form.controls['customerId'].enable();this.form.controls['followUpDate'].enable();this.formOpen=true;
  }

  openEdit(row:PaymentFollowUp):void{
    this.editing=row;this.error='';
    this.form.reset({customerId:row.customerId,followUpDate:row.followUpDate,promisedDate:row.promisedDate,promisedAmount:row.promisedAmount,note:row.note??'',status:row.status});
    this.form.controls['customerId'].disable();this.form.controls['followUpDate'].disable();this.formOpen=true;
  }

  save():void{
    if(this.form.invalid){this.form.markAllAsTouched();return;}
    const x=this.form.getRawValue();
    if(!this.editing&&x.promisedDate<x.followUpDate){this.error='Promised date cannot be before follow-up date.';return;}
    const request=this.editing
      ? this.api.updatePaymentFollowUp({id:this.editing.id,promisedDate:x.promisedDate,promisedAmount:Number(x.promisedAmount),note:x.note,status:x.status})
      : this.api.createPaymentFollowUp({customerId:Number(x.customerId),followUpDate:x.followUpDate,promisedDate:x.promisedDate,promisedAmount:Number(x.promisedAmount),note:x.note,status:x.status});
    request.subscribe({
      next:r=>{this.notice=r.message;this.formOpen=false;this.load();},
      error:e=>this.error=e?.error?.message??'Payment follow-up could not be saved.'
    });
  }

  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
