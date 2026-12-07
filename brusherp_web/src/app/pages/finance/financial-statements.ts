import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { FinanceService, FinancialStatement } from '../../core/services/finance.service';

@Component({
  selector:'app-financial-statements',
  standalone:true,
  imports:[CurrencyPipe,ReactiveFormsModule],
  templateUrl:'./financial-statements.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class FinancialStatementsPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  report:FinancialStatement|null=null;
  error='';
  readonly form:FormGroup;

  constructor(fb:FormBuilder,private readonly api:FinanceService){
    this.form=fb.nonNullable.group({reportType:['ProfitLoss',Validators.required],fromDate:[''],toDate:[this.today()]});
  }
  ngOnInit():void{this.load();}

  load():void{
    const x=this.form.getRawValue();
    if(x.reportType==='ProfitLoss'&&!x.fromDate){this.error='Select a from date for the P&L report.';return;}
    this.error='';
    this.api.financialStatements({
      searchValue:'',pageSize:200,pageNo:1,reportType:x.reportType,
      fromDate:x.fromDate||null,toDate:x.toDate||null
    }).subscribe({next:r=>this.report=r.data,error:e=>this.error=e?.error?.message??'Could not calculate financial statement.'});
  }
  print():void{window.print();}
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
