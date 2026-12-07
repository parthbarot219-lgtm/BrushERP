import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { FormsModule, ReactiveFormsModule, FormControl, FormGroup, Validators } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { finalize } from 'rxjs';
import { CORE_MASTERS, CoreMasterDefinition, MasterField } from '../../core/domain-classes/core-masters';
import { ConfirmationService } from '../../core/services/confirmation.service';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';
import { HasPermissionDirective } from '../../core/directives/has-permission.directive';

@Component({ selector: 'app-core-master', standalone: true, imports: [FormsModule, ReactiveFormsModule,HasPermissionDirective], templateUrl: './core-master.html', styleUrl: './core-master.scss' })
export class CoreMasterPage implements OnInit {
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

  constructor(
    private readonly route: ActivatedRoute,
    private readonly masters: CoreMasterService,
    private readonly confirmations: ConfirmationService
  ) { }

  ngOnInit(): void {
    const entity = this.route.snapshot.data['entity'] as string;
    this.definition = CORE_MASTERS[entity];
    this.resetForm();
    this.load();
  }

  load(): void {
    this.loading = true;
    this.error = '';
    this.masters.list(this.definition.entity, { searchValue: this.search, sortColumn: this.definition.searchColumn, sortDirection: 'ASC', pageSize: this.pageSize, pageNo: this.pageNo }).pipe(finalize(() => { this.loading = false; })).subscribe({
      next: result => { this.rows = result.data ?? []; this.totalRecord = result.totalRecord; },
      error: err => { this.error = err?.error?.message ?? 'Could not load records. Check the API and SQL Server connection.'; }
    });
  }

  openNew(): void { this.selectedId = undefined; this.editing = true; this.error = ''; this.resetForm(); }
  openEdit(row: MasterRow): void { this.selectedId = row.id; this.editing = true; this.error = ''; this.resetForm(row); }
  closeEditor(): void { this.editing = false; this.selectedId = undefined; }

  save(): void {
    if (this.form.invalid || this.saving) { this.form.markAllAsTouched(); return; }
    this.saving = true;
    this.error = '';
    const values = this.form.getRawValue() as Record<string, unknown>;
    const action = this.selectedId ? this.masters.update(this.definition.entity, this.selectedId, values) : this.masters.insert(this.definition.entity, values);
    action.subscribe({
      next: result => { this.saving = false; this.notice = result.message; this.closeEditor(); this.load(); },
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
    const map:Record<string,string>={'company-branch':'company','raw-material':'raw-material-master','raw-material-master':'raw-material-master','finished-product':'finished-product-master','supplier':'suppliers','dealer-customer':'dealers-customers','worker':'workers','chart-of-account':'chart-of-accounts','app-user':'users-roles'};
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
}
