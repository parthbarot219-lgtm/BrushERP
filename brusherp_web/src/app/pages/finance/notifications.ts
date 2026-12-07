import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe } from '@angular/common';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { ErpNotification, FinanceService } from '../../core/services/finance.service';

@Component({
  selector:'app-notifications',
  standalone:true,
  imports:[DatePipe,ReactiveFormsModule],
  templateUrl:'./notifications.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class NotificationsPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  rows:ErpNotification[]=[];
  formOpen=false;
  error='';
  notice='';
  readonly form:FormGroup;

  constructor(fb:FormBuilder,private readonly api:FinanceService){
    this.form=fb.nonNullable.group({
      category:['General',[Validators.required,Validators.maxLength(40)]],
      title:['',[Validators.required,Validators.maxLength(160)]],
      notificationMessage:['',[Validators.required,Validators.maxLength(500)]],
      severity:['Medium',Validators.required],
      referenceModule:['',[Validators.maxLength(40)]],
      referenceId:[null]
    });
  }

  ngOnInit():void{this.load();}

  generate():void{
    this.error='';
    this.api.generateNotifications().subscribe({
      next:r=>{this.notice=r.message;this.load();},
      error:e=>this.error=e?.error?.message??'Automatic notifications could not be generated.'
    });
  }

  load():void{
    this.api.notifications({searchValue:'',pageSize:200,pageNo:1}).subscribe({
      next:r=>this.rows=r.data??[],
      error:e=>this.error=e?.error?.message??'Could not load notifications.'
    });
  }

  openCreate():void{
    this.error='';
    this.form.reset({category:'General',title:'',notificationMessage:'',severity:'Medium',referenceModule:'',referenceId:null});
    this.formOpen=true;
  }

  save():void{
    if(this.form.invalid){this.form.markAllAsTouched();return;}
    const x=this.form.getRawValue();
    this.api.createNotification({
      category:x.category,title:x.title,notificationMessage:x.notificationMessage,severity:x.severity,
      referenceModule:x.referenceModule||null,referenceId:x.referenceId?Number(x.referenceId):null
    }).subscribe({
      next:r=>{this.notice=r.message;this.formOpen=false;this.load();},
      error:e=>this.error=e?.error?.message??'Notification could not be created.'
    });
  }

  done(row:ErpNotification):void{
    this.api.markNotificationDone(row.id).subscribe({
      next:r=>{this.notice=r.message;this.load();},
      error:e=>this.error=e?.error?.message??'Notification status could not be updated.'
    });
  }
}
