import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { FinanceService, TrialBalance } from '../../core/services/finance.service';

@Component({selector:'app-trial-balance',standalone:true,imports:[CurrencyPipe,ReactiveFormsModule],templateUrl:'./trial-balance.html',styleUrl:'../inventory/inventory-pages.scss'})
export class TrialBalancePage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 report:TrialBalance|null=null;error='';readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:FinanceService){this.form=fb.nonNullable.group({fromDate:[''],toDate:[''],accountGroup:['All',Validators.required]});}
 ngOnInit():void{this.load();}
 load():void{const x=this.form.getRawValue();this.api.trialBalance({searchValue:'',pageSize:200,pageNo:1,fromDate:x.fromDate||null,toDate:x.toDate||null,accountGroup:x.accountGroup==='All'?null:x.accountGroup}).subscribe({next:r=>this.report=r.data,error:e=>this.error=e?.error?.message??'Could not calculate trial balance.'});}
 print():void{window.print();}
}
