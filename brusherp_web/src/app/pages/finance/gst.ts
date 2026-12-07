import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { FinanceService, GstReport } from '../../core/services/finance.service';

@Component({selector:'app-gst-report',standalone:true,imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],templateUrl:'./gst.html',styleUrl:'../inventory/inventory-pages.scss'})
export class GstReportPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 report:GstReport|null=null;error='';readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:FinanceService){this.form=fb.nonNullable.group({reportType:['All',Validators.required],fromDate:[''],toDate:['']});}
 ngOnInit():void{this.load();}
 load():void{const x=this.form.getRawValue();this.api.gstReport({searchValue:'',pageSize:200,pageNo:1,reportType:x.reportType,fromDate:x.fromDate||null,toDate:x.toDate||null}).subscribe({next:r=>this.report=r.data,error:e=>this.error=e?.error?.message??'Could not load GST report.'});}
}
