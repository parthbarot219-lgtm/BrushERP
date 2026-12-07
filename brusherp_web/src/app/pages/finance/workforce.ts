import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe, DecimalPipe } from '@angular/common';
import { ActivatedRoute } from '@angular/router';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { FinanceService, WorkerAttendance, WorkerPayment, WorkerPayroll } from '../../core/services/finance.service';

@Component({
  selector:'app-workforce',
  standalone:true,
  imports:[CurrencyPipe,DatePipe,DecimalPipe,ReactiveFormsModule],
  templateUrl:'./workforce.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class WorkforcePage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  tab:'attendance'|'payments'|'payroll'='attendance';
  attendance:WorkerAttendance[]=[];
  payments:WorkerPayment[]=[];
  payroll:WorkerPayroll[]=[];
  workers:MasterRow[]=[];
  accounts:MasterRow[]=[];
  attendanceOpen=false;
  paymentOpen=false;
  error='';
  notice='';
  readonly attendanceForm:FormGroup;
  readonly paymentForm:FormGroup;

  constructor(fb:FormBuilder,private readonly api:FinanceService,private readonly masters:CoreMasterService,route:ActivatedRoute){
    this.tab=route.snapshot.routeConfig?.path==='worker-payments'?'payments':'attendance';
    this.attendanceForm=fb.nonNullable.group({
      workerId:[0,[Validators.required,Validators.min(1)]],
      attendanceDate:[this.today(),Validators.required],
      attendanceStatus:['Present',Validators.required],
      overTimeHours:[0,[Validators.required,Validators.min(0),Validators.max(24)]],
      remarks:['',[Validators.maxLength(500)]]
    });
    this.paymentForm=fb.nonNullable.group({
      workerId:[0,[Validators.required,Validators.min(1)]],
      paymentDate:[this.today(),Validators.required],
      paymentType:['Advance',Validators.required],
      paymentMode:['Cash',Validators.required],
      amount:[0.01,[Validators.required,Validators.min(0.01)]],
      reference:['',[Validators.maxLength(120)]],
      remarks:['',[Validators.maxLength(500)]],
      wagesPayableAccountId:[0,[Validators.required,Validators.min(1)]],
      paymentAccountId:[0,[Validators.required,Validators.min(1)]]
    });
  }

  ngOnInit():void{
    this.load();
    this.masters.list('worker',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({
      next:r=>{this.workers=(r.data??[]).filter(x=>x['status']==='Active'&&!x['isDeleted']);this.setDefaultIds();}
    });
    this.masters.list('chart-of-account',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({
      next:r=>{this.accounts=(r.data??[]).filter(x=>x['status']==='Active'&&!x['isDeleted']);this.setDefaultIds();}
    });
  }

  load():void{
    this.error='';
    this.api.workerAttendance({searchValue:'',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.attendance=r.data??[],error:e=>this.error=e?.error?.message??'Could not load attendance.'
    });
    this.api.workerPayments({searchValue:'',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.payments=r.data??[],error:e=>this.error=e?.error?.message??'Could not load worker payments.'
    });
    this.api.workerPayroll({searchValue:'',pageSize:200,pageNo:1,fromDate:null,toDate:null}).subscribe({
      next:r=>this.payroll=r.data??[],error:e=>this.error=e?.error?.message??'Could not calculate worker payroll.'
    });
  }

  setDefaultIds():void{
    if(!this.attendanceForm.controls['workerId'].value){this.attendanceForm.controls['workerId'].setValue(Number(this.workers[0]?.['id']??0));}
    if(!this.paymentForm.controls['workerId'].value){this.paymentForm.controls['workerId'].setValue(Number(this.workers[0]?.['id']??0));}
    const wages=this.accounts.find(a=>a['name']==='Wages Payable'||a['subgroup']==='Wages Payable');
    const payment=this.accounts.find(a=>a['accountGroup']==='Assets');
    if(!this.paymentForm.controls['wagesPayableAccountId'].value){this.paymentForm.controls['wagesPayableAccountId'].setValue(Number(wages?.['id']??0));}
    if(!this.paymentForm.controls['paymentAccountId'].value){this.paymentForm.controls['paymentAccountId'].setValue(Number(payment?.['id']??0));}
  }

  openAttendance():void{
    this.attendanceOpen=true;this.error='';
    this.attendanceForm.reset({workerId:Number(this.workers[0]?.['id']??0),attendanceDate:this.today(),attendanceStatus:'Present',overTimeHours:0,remarks:''});
  }

  saveAttendance():void{
    if(this.attendanceForm.invalid){this.attendanceForm.markAllAsTouched();return;}
    const x=this.attendanceForm.getRawValue();
    this.api.createWorkerAttendance({workerId:Number(x.workerId),attendanceDate:x.attendanceDate,attendanceStatus:x.attendanceStatus,overTimeHours:Number(x.overTimeHours),remarks:x.remarks||null}).subscribe({
      next:r=>{this.notice=r.message;this.attendanceOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Attendance could not be recorded.'
    });
  }

  openPayment():void{
    this.paymentOpen=true;this.error='';
    this.setDefaultIds();
  }

  savePayment():void{
    if(this.paymentForm.invalid){this.paymentForm.markAllAsTouched();return;}
    const x=this.paymentForm.getRawValue();
    const paymentType=x.paymentType==='Salary Payment'?'Salary':x.paymentType==='Wage Payment'?'Piece Wage':x.paymentType;
    this.api.createWorkerPayment({
      workerId:Number(x.workerId),paymentDate:x.paymentDate,paymentType:paymentType,paymentMode:x.paymentMode,
      amount:Number(x.amount),reference:x.reference||null,remarks:x.remarks||null,
      wagesPayableAccountId:Number(x.wagesPayableAccountId),paymentAccountId:Number(x.paymentAccountId)
    }).subscribe({
      next:r=>{this.notice=r.message;this.paymentOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Worker payment could not be recorded.'
    });
  }

  wagesAccounts():MasterRow[]{return this.accounts.filter(a=>a['name']==='Wages Payable'||a['subgroup']==='Wages Payable'||String(a['name']??'').toLowerCase().includes('wages')); }
  paymentAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Assets'); }
  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
