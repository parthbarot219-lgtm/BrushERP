import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { DatePipe } from '@angular/common';
import { AuditLogEntry, BackupRecord, FinanceService } from '../../core/services/finance.service';

@Component({
  selector:'app-backup-audit',
  standalone:true,
  imports:[DatePipe],
  templateUrl:'./backup-audit.html',
  styleUrl:'../inventory/inventory-pages.scss'
})
export class BackupAuditPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  audit:AuditLogEntry[]=[];
  backups:BackupRecord[]=[];
  tab:'audit'|'backup'='audit';
  error='';
  notice='';
  restoreMessage='';

  constructor(private readonly api:FinanceService){}
  ngOnInit():void{this.load();}

  load():void{
    const request={searchValue:'',pageSize:200,pageNo:1};
    this.api.auditLog(request).subscribe({next:r=>this.audit=r.data??[],error:e=>this.error=e?.error?.message??'Could not load audit log.'});
    this.api.backups(request).subscribe({next:r=>this.backups=r.data??[],error:e=>this.error=e?.error?.message??'Could not load backup history.'});
  }

  exportAudit():void{
    const manifest={
      brushERPBackup:true,
      type:'audit-export',
      createdAt:new Date().toISOString(),
      recordCount:this.audit.length,
      audit:this.audit
    };
    this.downloadJson(manifest,`BrushERP-audit-${this.today()}.json`);
    this.recordBackup('Audit export',manifest.recordCount,manifest);
  }

  exportManifest():void{
    const manifest={
      brushERPBackup:true,
      type:'manifest',
      createdAt:new Date().toISOString(),
      scope:'database-metadata-and-audit-log',
      auditRecordCount:this.audit.length,
      backupRecordCount:this.backups.length
    };
    this.downloadJson(manifest,`BrushERP-manifest-${this.today()}.json`);
    this.recordBackup('Manifest',manifest.auditRecordCount,manifest);
  }

  validateRestore(event:Event):void{
    const input=event.target as HTMLInputElement;
    const file=input.files?.[0];
    if(!file)return;
    const reader=new FileReader();
    reader.onload=()=>{
      try{
        const value=JSON.parse(String(reader.result));
        if(value?.brushERPBackup!==true)throw new Error('Not a BrushERP backup manifest.');
        if(!value.type||!value.createdAt)throw new Error('Required backup fields are missing.');
        this.restoreMessage='Valid BrushERP backup structure detected. Database records are not overwritten automatically; restore it through your controlled SQL Server/SSMS backup process.';
        this.error='';
      }catch(e){
        this.restoreMessage='';
        this.error=e instanceof Error?e.message:'Invalid backup JSON.';
      }
    };
    reader.readAsText(file);
  }

  private recordBackup(name:string,recordCount:number,manifest:unknown):void{
    this.api.createBackup({
      backupName:`${name} ${this.today()}`,
      backupType:name==='Audit export'?'Audit Export':'Manifest',
      recordCount,
      manifestJson:JSON.stringify(manifest)
    }).subscribe({
      next:r=>{this.notice=r.message;this.load();},
      error:e=>this.error=e?.error?.message??'Backup metadata could not be recorded.'
    });
  }

  private downloadJson(value:unknown,fileName:string):void{
    const blob=new Blob([JSON.stringify(value,null,2)],{type:'application/json'});
    const url=URL.createObjectURL(blob);
    const anchor=document.createElement('a');
    anchor.href=url;anchor.download=fileName;anchor.click();URL.revokeObjectURL(url);
  }

  private today():string{const d=new Date();return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;}
}
