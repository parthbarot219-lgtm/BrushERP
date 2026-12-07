import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DatePipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { Expense, FinanceService } from '../../core/services/finance.service';

@Component({selector:'app-expenses',standalone:true,imports:[CurrencyPipe,DatePipe,ReactiveFormsModule],templateUrl:'./expenses.html',styleUrl:'../inventory/inventory-pages.scss'})
export class ExpensesPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
 rows:Expense[]=[];accounts:MasterRow[]=[];error='';notice='';formOpen=false;readonly form:FormGroup;
 constructor(fb:FormBuilder,private readonly api:FinanceService,private readonly masters:CoreMasterService){this.form=fb.nonNullable.group({expenseDate:[this.today(),Validators.required],category:['',[Validators.required,Validators.maxLength(80)]],paymentMode:['Cash',Validators.required],amount:[0.01,[Validators.required,Validators.min(0.01)]],expenseAccountId:[0,[Validators.required,Validators.min(1)]],paymentAccountId:[0,[Validators.required,Validators.min(1)]],note:['',[Validators.maxLength(500)]]});}
 ngOnInit():void{this.load();this.masters.list('chart-of-account',{searchValue:'',sortColumn:'Name',sortDirection:'ASC',pageSize:200,pageNo:1}).subscribe({next:r=>{this.accounts=(r.data??[]).filter(x=>x['status']==='Active'&&!x['isDeleted']);if(!this.formOpen){this.form.controls['expenseAccountId'].setValue(Number(this.expenseAccounts()[0]?.['id']??0));this.form.controls['paymentAccountId'].setValue(Number(this.paymentAccounts()[0]?.['id']??0));}}});}
 expenseAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Expenses');}
 paymentAccounts():MasterRow[]{return this.accounts.filter(a=>a['accountGroup']==='Assets');}
 load():void{this.api.expenses({searchValue:'',pageSize:200,pageNo:1}).subscribe({next:r=>this.rows=r.data??[],error:e=>this.error=e?.error?.message??'Could not load expenses.'});}
 open():void{this.error='';this.formOpen=true;this.form.reset({expenseDate:this.today(),category:'',paymentMode:'Cash',amount:0.01,expenseAccountId:Number(this.expenseAccounts()[0]?.['id']??0),paymentAccountId:Number(this.paymentAccounts()[0]?.['id']??0),note:''});}
 save():void{if(this.form.invalid){this.form.markAllAsTouched();return;}const x=this.form.getRawValue();if(Number(x.expenseAccountId)===Number(x.paymentAccountId)){this.error='Choose different expense and payment accounts.';return;}this.api.createExpense({expenseDate:x.expenseDate,category:x.category.trim(),paymentMode:x.paymentMode,amount:Number(x.amount),expenseAccountId:Number(x.expenseAccountId),paymentAccountId:Number(x.paymentAccountId),note:x.note}).subscribe({next:r=>{this.notice=r.message;this.formOpen=false;this.load();},error:e=>this.error=e?.error?.message??'Expense could not be recorded.'});}
 private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
