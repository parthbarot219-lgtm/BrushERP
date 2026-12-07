import { Component, OnInit } from '@angular/core';
import { CurrencyPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule } from '@angular/forms';
import { FinanceService, TrialBalance } from '../../core/services/finance.service';

@Component({
  selector:'app-cash-bank',
  standalone:true,
  imports:[CurrencyPipe,ReactiveFormsModule],
  templateUrl:'./cash-bank.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class CashBankPage implements OnInit {
  mode:'Cash'|'Bank';
  report:TrialBalance|null=null;
  error='';
  readonly form:FormGroup;

  constructor(fb:FormBuilder,private readonly api:FinanceService){
    this.mode=location.pathname.endsWith('/bank-book')?'Bank':'Cash';
    this.form=fb.nonNullable.group({fromDate:[''],toDate:['']});
  }
  ngOnInit():void{this.load();}
  load():void{const x=this.form.getRawValue();this.api.trialBalance({searchValue:'',pageSize:200,pageNo:1,fromDate:x.fromDate||null,toDate:x.toDate||null,accountGroup:'Assets'}).subscribe({next:r=>this.report=r.data,error:e=>this.error=e?.error?.message??'Could not load account book.'});}
  rows(){return (this.report?.entries??[]).filter(r=>this.mode==='Cash'?/\bcash\b/i.test(r.name):/\bbank\b/i.test(r.name));}
  balance(r:{closingDebit:number;closingCredit:number}):number{return r.closingDebit-r.closingCredit;}
  print():void{window.print();}
}
