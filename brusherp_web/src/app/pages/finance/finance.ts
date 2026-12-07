import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router } from '@angular/router';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { AccountingVoucher, FinanceService, PartyLedger } from '../../core/services/finance.service';

@Component({selector:'app-finance',standalone:true,imports:[CurrencyPipe,DatePipe,ReactiveFormsModule],templateUrl:'./finance.html',styleUrl:'../inventory/inventory-pages.scss'})
export class FinancePage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 readonly ledgerMode:boolean;vouchers:AccountingVoucher[]=[];accounts:MasterRow[]=[];customers:MasterRow[]=[];suppliers:MasterRow[]=[];ledger:PartyLedger|null=null;error='';notice='';formOpen=false;readonly form:FormGroup;readonly ledgerForm:FormGroup;
 constructor(fb:FormBuilder,private readonly api:FinanceService,private readonly masters:CoreMasterService,router:Router){this.ledgerMode=router.url.startsWith('/ledger');this.form=fb.nonNullable.group({voucherDate:[this.today(),Validators.required],voucherType:['Journal',Validators.required],debitAccountId:[0,[Validators.required,Validators.min(1)]],creditAccountId:[0,[Validators.required,Validators.min(1)]],amount:[0.01,[Validators.required,Validators.min(0.01)]],partyType:['None',Validators.required],partyId:[0],partySide:['Debit'],narration:['',[Validators.required,Validators.maxLength(300)]],reference:['']});this.ledgerForm=fb.nonNullable.group({partyType:['Customer',Validators.required],partyId:[0,[Validators.required,Validators.min(1)]],fromDate:[''],toDate:['']});}
 ngOnInit():void{const req={searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1};this.masters.list('chart-of-account',req).subscribe({next:r=>this.accounts=(r.data??[]).filter(x=>x['status']==='Active')});this.masters.list('dealer-customer',{...req,sortColumn:'BusinessName'}).subscribe({next:r=>this.customers=(r.data??[]).filter(x=>x['status']==='Active')});this.masters.list('supplier',req).subscribe({next:r=>this.suppliers=(r.data??[]).filter(x=>x['status']==='Active')});if(this.ledgerMode)this.loadLedger();else this.loadVouchers();}
 loadVouchers():void{this.api.vouchers({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>this.vouchers=r.data??[],error:e=>this.error=e?.error?.message??'Could not load vouchers.'});}
 loadLedger():void{const x=this.ledgerForm.getRawValue();if(this.ledgerForm.invalid)return;this.api.partyLedger({searchValue:'',pageSize:200,pageNo:1,partyType:x.partyType,partyId:Number(x.partyId),fromDate:x.fromDate||null,toDate:x.toDate||null}).subscribe({next:r=>this.ledger=r.data,error:e=>this.error=e?.error?.message??'Could not load party ledger.'});}
 open():void{this.formOpen=true;this.error='';const d=this.accounts[0],c=this.accounts.find(a=>Number(a['id'])!==Number(d?.['id']));this.form.reset({voucherDate:this.today(),voucherType:'Journal',debitAccountId:Number(d?.['id']??0),creditAccountId:Number(c?.['id']??0),amount:0.01,partyType:'None',partyId:0,partySide:'Debit',narration:'',reference:''});}
 parties():MasterRow[]{return this.ledgerForm.controls['partyType'].value==='Supplier'?this.suppliers:this.customers;}
 formParties():MasterRow[]{return this.form.controls['partyType'].value==='Supplier'?this.suppliers:this.customers;}
 partyChanged():void{this.form.controls['partyId'].setValue(Number(this.formParties()[0]?.['id']??0));}
 ledgerPartyChanged():void{this.ledgerForm.controls['partyId'].setValue(Number(this.parties()[0]?.['id']??0));this.ledger=null;}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue();if(Number(x.debitAccountId)===Number(x.creditAccountId)){this.error='Choose different debit and credit accounts.';return;}const has=x.partyType!=='None';this.api.createVoucher({voucherDate:x.voucherDate,voucherType:x.voucherType,debitAccountId:Number(x.debitAccountId),creditAccountId:Number(x.creditAccountId),amount:Number(x.amount),partyType:has?x.partyType:null,partyId:has?Number(x.partyId):null,partySide:has?x.partySide:null,narration:x.narration,reference:x.reference}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.loadVouchers();},error:e=>this.error=e?.error?.message??'Voucher could not be posted.'});}
 reverse(v:AccountingVoucher):void{
  if(v.isReversed){this.error='This voucher is already reversed.';return;}
  if(!window.confirm(`Reverse voucher ${v.voucherNumber}? This creates an opposite linked voucher and does not delete the original.`))return;
  this.api.reverseVoucher(v.id).subscribe({next:r=>{this.notice=r.message;this.loadVouchers();},error:e=>this.error=e?.error?.message??'Voucher could not be reversed.'});
 }
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
