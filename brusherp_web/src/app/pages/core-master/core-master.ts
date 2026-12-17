import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { FormsModule, ReactiveFormsModule, FormControl, FormGroup, Validators } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { finalize } from 'rxjs';
import { CORE_MASTERS, CoreMasterDefinition, MasterField } from '../../core/domain-classes/core-masters';
import { ConfirmationService } from '../../core/services/confirmation.service';
import { BrushERPRole, CoreMasterService, MasterRow, RolePermissionRow, RolePresetRow } from '../../core/services/core-master.service';
import { HasPermissionDirective } from '../../core/directives/has-permission.directive';

@Component({ selector: 'app-core-master', standalone: true, imports: [FormsModule, ReactiveFormsModule,HasPermissionDirective], templateUrl: './core-master.html', styleUrl: './core-master.scss' })
export class CoreMasterPage implements OnInit {
  private readonly dynamicOptions: Record<string, Array<{ value: number; label: string; parentId?: number }>> = {};
  private readonly pageChangeDetection = registerPageChangeDetector();
  definition!: CoreMasterDefinition;
  rows: MasterRow[] = [];
  form = new FormGroup<Record<string, FormControl>>({});
  selectedId?: number;
  search = '';
  pageNo = 1;
  readonly pageSize = 10;
  totalRecord = 0;
  loading = false;
  saving = false;
  editing = false;
  error = '';
  notice = '';
  tab:'users'|'roles'='users';
  roles:BrushERPRole[]=[];
  rolePermissions:RolePermissionRow[]=[];
  rolePresets:RolePresetRow[]=[];
  selectedRole:BrushERPRole|null=null;
  presetName='Sales Team';
  roleName='';
  roleActive=true;
  roleModules:RolePermissionRow[]=[];
  userRolePermissions:RolePermissionRow[]=[];

  constructor(
    private readonly route: ActivatedRoute,
    private readonly masters: CoreMasterService,
    private readonly confirmations: ConfirmationService
  ) { }

  ngOnInit(): void {
    const entity = this.route.snapshot.data['entity'] as string;
    this.definition = CORE_MASTERS[entity];
    this.resetForm();
    this.loadDynamicOptions();
    this.load();
    if(entity==='app-user')this.loadRoles();
  }

  load(): void {
    this.loading = true;
    this.error = '';
    this.masters.list(this.definition.entity, { searchValue: this.search, sortColumn: this.definition.searchColumn, sortDirection: 'ASC', pageSize: this.pageSize, pageNo: this.pageNo }).pipe(finalize(() => { this.loading = false; })).subscribe({
      next: result => { this.rows = result.data ?? []; this.totalRecord = result.totalRecord; },
      error: err => { this.error = err?.error?.message ?? 'Could not load records. Check the API and SQL Server connection.'; }
    });
  }

  openNew(): void { this.selectedId = undefined; this.editing = true; this.error = ''; this.resetForm(); this.loadDynamicOptions(); if(this.definition.entity==='app-user')this.userRoleChanged(); }
  openEdit(row: MasterRow): void { this.selectedId = row.id; this.editing = true; this.error = ''; this.resetForm(row); this.loadDynamicOptions(); if(this.definition.entity==='app-user')this.userRoleChanged(); }
  closeEditor(): void { this.editing = false; this.selectedId = undefined; }

  save(): void {
    if (this.form.invalid || this.saving) { this.form.markAllAsTouched(); return; }
    if(this.definition.entity==='app-user'){
      const values=this.form.getRawValue() as Record<string,unknown>;
      const current=JSON.parse(localStorage.getItem('brusherp-user')||'{}') as {username?:string;role?:string};
      if(String(values['username']??'')===current.username&&String(values['role']??'')!==current.role){
        void this.confirmations.confirm('Warning: changing the currently logged-in user role may reduce access immediately. Continue?').then(ok=>{if(ok)this.submitSave(values);});
        return;
      }
      this.submitSave(values);return;
    }
    const values=this.form.getRawValue() as Record<string,unknown>;
    this.submitSave(values);
  }
  private submitSave(values:Record<string,unknown>):void{
    this.saving = true;
    this.error = '';
    const action = this.selectedId ? this.masters.update(this.definition.entity, this.selectedId, values) : this.masters.insert(this.definition.entity, values);
    action.subscribe({
      next: result => {
        this.saving = false;
        if (result.errorCode) { this.error = result.message; return; }
        this.notice = result.message; this.closeEditor(); this.load();
      },
      error: err => { this.saving = false; this.error = err?.error?.message ?? 'Save failed.'; }
    });
  }

  remove(row: MasterRow): void {
    void this.confirmations.confirm(`Archive this ${this.definition.title.toLowerCase()} record?`).then(confirmed => {
      if (!confirmed) return;
      this.masters.delete(this.definition.entity, row.id).subscribe({
        next: result => { this.notice = result.message; this.load(); },
        error: err => this.error = err?.error?.message ?? 'Archive failed.'
      });
    });
  }

  setTab(tab:'users'|'roles'):void{this.tab=tab;if(tab==='roles')this.loadRoles();}
  loadRoles():void{
    this.masters.roles().subscribe({next:r=>{this.roles=r.data??[];const roleField=this.definition.fields.find(f=>f.key==='role');if(roleField)roleField.options=this.roles.filter(x=>x.isActive).map(x=>x.name);if(this.roles.length&&!this.selectedRole)this.selectRole(this.roles[0]);},error:e=>this.error=e?.error?.message??'Could not load roles.'});
    this.masters.rolePresets().subscribe({next:r=>this.rolePresets=r.data??[],error:e=>this.error=e?.error?.message??'Could not load role presets.'});
  }
  selectRole(role:BrushERPRole):void{
    this.selectedRole=role;this.roleName=role.name;this.roleActive=role.isActive;
    this.masters.rolePermissions(role.id).subscribe({next:r=>{
      const rows=r.data??[];
      this.rolePermissions=rows.map(p=>role.isAdmin?{...p,canView:true,canAdd:true,canEdit:true,canDelete:true,canPrint:true,canExport:true}:p);
      this.roleModules=this.groupedModules(this.rolePermissions);
    },error:e=>this.error=e?.error?.message??'Could not load role permissions.'});
  }
  createRole():void{
    if(!this.roleName.trim()){this.error='Role name is required.';return;}
    this.masters.createRole(this.roleName.trim()).subscribe({next:r=>{this.notice=r.message;this.loadRoles();},error:e=>this.error=e?.error?.message??'Role could not be created.'});
  }
  updateRole():void{
    if(!this.selectedRole||this.selectedRole.isAdmin)return;
    const current=JSON.parse(localStorage.getItem('brusherp-user')||'{}') as {role?:string};
    if((current.role===this.selectedRole.name&&!this.roleActive)||current.role===this.selectedRole.name&&this.roleName.trim()!==this.selectedRole.name){
      void this.confirmations.confirm('Warning: this role is used by the currently logged-in user. Updating it may reduce access. Continue?').then(ok=>{if(ok)this.submitRoleUpdate();});
      return;
    }
    this.submitRoleUpdate();
  }
  private submitRoleUpdate():void{
    if(!this.selectedRole)return;
    this.masters.updateRole(this.selectedRole.id,this.roleName.trim(),this.roleActive).subscribe({next:r=>{this.notice=r.message;this.loadRoles();},error:e=>this.error=e?.error?.message??'Role could not be updated.'});
  }
  saveRolePermissions():void{
    if(!this.selectedRole||this.selectedRole.isAdmin)return;
    const current=JSON.parse(localStorage.getItem('brusherp-user')||'{}') as {role?:string};
    const removesUsersRole=!!(current.role===this.selectedRole.name)&&!this.roleModules.find(p=>p.moduleKey==='users-roles')?.canView;
    if(removesUsersRole){
      void this.confirmations.confirm('Warning: removing Users & Roles access from your current role may lock you out of this screen. Continue?').then(ok=>{if(ok)this.submitRolePermissions();});
      return;
    }
    this.submitRolePermissions();
  }
  private submitRolePermissions():void{
    if(!this.selectedRole)return;
    this.masters.saveRolePermissions(this.selectedRole.id,this.roleModules).subscribe({next:r=>{this.notice=r.message;this.selectRole(this.selectedRole!);},error:e=>this.error=e?.error?.message??'Role permissions could not be saved.'});
  }
  applyPreset():void{
    if(!this.selectedRole||this.selectedRole.isAdmin)return;
    if(this.presetName==='Admin'){
      for(const p of this.roleModules)Object.assign(p,{canView:true,canAdd:true,canEdit:true,canDelete:true,canPrint:true,canExport:true});
      return;
    }
    for(const p of this.roleModules)Object.assign(p,{canView:false,canAdd:false,canEdit:false,canDelete:false,canPrint:false,canExport:false});
    for(const preset of this.rolePresets.filter(p=>p.presetName===this.presetName)){
      const row=this.roleModules.find(p=>p.moduleKey===preset.moduleKey);
      if(row)Object.assign(row,{canView:preset.canView,canAdd:preset.canAdd,canEdit:preset.canEdit,canDelete:preset.canDelete,canPrint:preset.canPrint,canExport:preset.canExport});
    }
  }
  toggleView(row:RolePermissionRow):void{if(!row.canView)Object.assign(row,{canAdd:false,canEdit:false,canDelete:false,canPrint:false,canExport:false});}
  toggleAction(row:RolePermissionRow,action:'canAdd'|'canEdit'|'canDelete'|'canPrint'|'canExport'):void{if(row[action])row.canView=true;}
  selectAllRow(row:RolePermissionRow):void{
    const all=row.canView&&row.canAdd&&row.canEdit&&row.canDelete&&row.canPrint&&row.canExport;
    Object.assign(row,{canView:!all,canAdd:!all,canEdit:!all,canDelete:!all,canPrint:!all,canExport:!all});
  }
  selectAllGroup(group:string):void{
    const rows=this.roleModules.filter(p=>this.moduleGroup(p.moduleKey)===group);
    const all=rows.every(p=>p.canView&&p.canAdd&&p.canEdit&&p.canDelete&&p.canPrint&&p.canExport);
    for(const p of rows)Object.assign(p,{canView:!all,canAdd:!all,canEdit:!all,canDelete:!all,canPrint:!all,canExport:!all});
  }
  selectAllRole():void{
    const all=this.roleModules.every(p=>p.canView&&p.canAdd&&p.canEdit&&p.canDelete&&p.canPrint&&p.canExport);
    for(const p of this.roleModules)Object.assign(p,{canView:!all,canAdd:!all,canEdit:!all,canDelete:!all,canPrint:!all,canExport:!all});
  }
  roleAllowedSummary():string{const count=this.roleModules.filter(p=>p.canView).length;return `${count} module${count===1?'':'s'} allowed`;}
  userRoleChanged():void{
    const name=String(this.form.controls['role']?.value??'');
    const role=this.roles.find(r=>r.name===name);
    if(!role){this.userRolePermissions=[];return;}
    this.masters.rolePermissions(role.id).subscribe({next:r=>this.userRolePermissions=r.data??[],error:()=>this.userRolePermissions=[]});
  }
  userRoleSummary():string{
    const name=String(this.form.controls['role']?.value??'');
    const count=this.userRolePermissions.filter(p=>p.canView).length;
    return name?`${name}: ${count} module${count===1?'':'s'} allowed`: 'Select a role';
  }
  roleFieldValueChanged():void{}
  groupedModules(rows:RolePermissionRow[]):RolePermissionRow[]{return rows.filter(p=>p.moduleKey).sort((a,b)=>this.moduleGroup(a.moduleKey).localeCompare(this.moduleGroup(b.moduleKey))||a.moduleKey.localeCompare(b.moduleKey));}
  groups():string[]{return ['Master','Purchase','Stock','Production','Packaging','Workers','Sales','Accounts & GST','Reports','Admin'];}
  moduleGroup(key:string):string{
    if(['company','raw-material-master','finished-product-master','suppliers','dealers-customers','workers','chart-of-accounts','dealer-price-list'].includes(key))return 'Master';
    if(['purchase-requisition','purchase','grn','purchase-invoice','purchase-return','supplier-payment'].includes(key))return 'Purchase';
    if(['raw-material-stock','physical-verification','finished-goods','barcodes','barcode-management'].includes(key))return 'Stock';
    if(['bom','production','job-cards','material-issue','production-entry','quality-control','quality-checkpoint','rework'].includes(key))return 'Production';
    if(['packaging-configuration','packaging-bom','packing-entry'].includes(key))return 'Packaging';
    if(['attendance','worker-payments'].includes(key))return 'Workers';
    if(['sales-quotation','sales-order','sales-invoice','pos','dispatch','delivery-challan','receipt','sales-return','payment-follow-up','dealer-portal'].includes(key))return 'Sales';
    if(['vouchers','ledger','trial-balance','cash-book','bank-book','financial-statements','expenses','gst','gst-maintenance'].includes(key))return 'Accounts & GST';
    if(['reports','notifications','backup-audit'].includes(key))return 'Reports';
    return 'Admin';
  }
  modulesInGroup(group:string):RolePermissionRow[]{return this.roleModules.filter(p=>this.moduleGroup(p.moduleKey)===group);}

  display(row: MasterRow, key: string): string {
    const value = row[key];
    if (value === null || value === undefined || value === '') return '—';
    if (typeof value === 'boolean') return value ? 'Yes' : 'No';
    if (typeof value === 'number' && /price|balance|salary|creditLimit/i.test(key)) return new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 2 }).format(value);
    return String(value);
  }

  previous(): void { if (this.pageNo > 1) { this.pageNo--; this.load(); } }
  next(): void { if (this.pageNo * this.pageSize < this.totalRecord) { this.pageNo++; this.load(); } }
  get pageCount(): number { return Math.max(1, Math.ceil(this.totalRecord / this.pageSize)); }
  get visibleEnd(): number { return Math.min(this.pageNo * this.pageSize, this.totalRecord); }
  printPage(): void { window.print(); }
  permissionKey():string{
    const map:Record<string,string>={'company-branch':'company','raw-material':'raw-material-master','raw-material-master':'raw-material-master','raw-material-category':'raw-material-master','raw-material-subcategory':'raw-material-master','finished-product':'finished-product-master','final-product-category':'finished-product-master','final-product-subcategory':'finished-product-master','supplier':'suppliers','dealer-customer':'dealers-customers','worker':'workers','chart-of-account':'chart-of-accounts','app-user':'users-roles'};
    return map[this.definition?.entity]??this.definition?.entity??'';
  }
  exportCsv():void{
    const headers=this.definition.columns.map(c=>c.label);
    const escape=(v:unknown)=>`"${String(v??'').replaceAll('"','""')}"`;
    const csv=[headers.map(escape).join(','),...this.rows.map(row=>this.definition.columns.map(c=>escape(this.display(row,c.key))).join(','))].join('\r\n');
    const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));
    const anchor=document.createElement('a');anchor.href=url;anchor.download=`${this.definition.entity}.csv`;anchor.click();URL.revokeObjectURL(url);
  }

  private resetForm(row?: MasterRow): void {
    const controls: Record<string, FormControl> = {};
    for (const field of this.definition.fields) {
      const validators = [];
      if (field.required) validators.push(Validators.required);
      if (field.min !== undefined) validators.push(Validators.min(field.min));
      const existing = row?.[field.key];
      const initial = existing !== undefined ? existing : field.defaultValue !== undefined ? field.defaultValue : field.type === 'number' ? 0 : field.type === 'checkbox' ? false : '';
      controls[field.key] = new FormControl(initial, validators);
    }
    this.form = new FormGroup(controls);
  }

  optionsFor(field: MasterField): Array<{ value: number; label: string; parentId?: number }> {
    const options = field.optionsSource ? this.dynamicOptions[field.optionsSource] ?? [] : [];
    if (!field.optionDependsOn) return options;
    const parentId = Number(this.form.controls[field.optionDependsOn]?.value);
    return parentId > 0 ? options.filter(option => option.parentId === parentId) : [];
  }

  fieldChanged(field: MasterField): void {
    if (field.key === 'categoryId' && this.form.controls['subcategoryId'])
      this.form.controls['subcategoryId'].setValue(null);
  }

  private loadDynamicOptions(): void {
    const sources = new Set(this.definition.fields.map(field => field.optionsSource).filter((source): source is string => !!source));
    for (const entity of sources) {
      this.masters.listAll(entity).subscribe({
        next: rows => {
          this.dynamicOptions[entity] = rows
            .filter(row => row['status'] === 'Active')
            .map(row => ({
              value: row.id,
              label: String(row['name'] ?? ''),
              parentId: Number(row['categoryId']) || undefined
            }));
        },
        error: err => this.error = err?.error?.message ?? `Could not load ${entity} options.`
      });
    }
  }
}
