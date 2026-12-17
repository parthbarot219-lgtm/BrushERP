import { Component, OnInit } from '@angular/core';
import { registerPageChangeDetector } from '../../core/services/page-change-detection.service';
import { CurrencyPipe, DecimalPipe } from '@angular/common';
import { FormBuilder, FormGroup, FormsModule, ReactiveFormsModule, Validators } from '@angular/forms';
import { finalize } from 'rxjs';
import { ConfirmationService } from '../../core/services/confirmation.service';
import { RawMaterial, RawMaterialInput, RawMaterialService, RawMaterialSupplierOption } from '../../core/services/raw-material.service';
import { CoreMasterService, MasterRow } from '../../core/services/core-master.service';

@Component({ selector: 'app-raw-material-master', standalone: true, imports: [ReactiveFormsModule, FormsModule, CurrencyPipe, DecimalPipe], templateUrl: './raw-material-master.html', styleUrl: './raw-material-master.scss' })
export class RawMaterialMasterPage implements OnInit {
  private readonly pageChangeDetection = registerPageChangeDetector();
  rows: RawMaterial[] = []; selected?: RawMaterial; search = ''; pageNo = 1; pageSize = 10; totalRecord = 0; loading = false; saving = false; error = ''; notice = ''; editing = false;
  categories: MasterRow[] = []; subcategories: MasterRow[] = []; suppliers: RawMaterialSupplierOption[] = [];
  readonly units = ['Kg', 'Gm', 'Pcs', 'Ltr', 'Mtr', 'Box'];
  readonly form: FormGroup;

  constructor(
    private readonly materials: RawMaterialService,
    private readonly masters: CoreMasterService,
    private readonly confirmations: ConfirmationService,
    fb: FormBuilder
  ) {
    this.form = fb.nonNullable.group({
    code: ['', [Validators.required, Validators.maxLength(50)]], name: ['', [Validators.required, Validators.maxLength(160)]],
    categoryId: [null as number | null, Validators.required], subcategoryId: [null as number | null], unit: ['Kg', Validators.required], purchaseRate: [0, [Validators.required, Validators.min(0)]],
    gstPercent: [0, [Validators.min(0), Validators.max(100)]], hsn: [''], minimumStock: [0, Validators.min(0)], openingStock: [0, Validators.min(0)],
    preferredSupplierId: [null as number | null], preferredSupplier: [''], storageLocation: [''], status: ['Active' as 'Active' | 'Inactive', Validators.required]
    });
  }
  ngOnInit(): void { this.load(); this.loadClassificationOptions(); }
  load(): void {
    this.loading = true; this.error = '';
    this.materials.list({ searchValue: this.search, sortColumn: 'Name', sortDirection: 'ASC', pageSize: this.pageSize, pageNo: this.pageNo }).pipe(finalize(() => { this.loading = false; })).subscribe({
      next: result => { this.rows = result.data ?? []; this.totalRecord = result.totalRecord; },
      error: err => { this.error = err?.error?.message ?? 'Could not load raw materials. Check the API and database connection.'; }
    });
  }
  openNew(): void {
    this.selected = undefined; this.editing = true; this.error = '';
    this.form.reset({ code: '', name: '', categoryId: null, subcategoryId: null, unit: 'Kg', purchaseRate: 0, gstPercent: 0, hsn: '', minimumStock: 0, openingStock: 0, preferredSupplierId: null, preferredSupplier: '', storageLocation: '', status: 'Active' });
    this.loadEditorOptions();
  }
  openEdit(row: RawMaterial): void {
    this.selected = row; this.editing = true; this.error = '';
    this.form.patchValue({ ...row, hsn: row.hsn ?? '', preferredSupplier: row.preferredSupplier ?? '', storageLocation: row.storageLocation ?? '' });
    this.loadEditorOptions();
  }
  closeEditor(): void { this.editing = false; this.selected = undefined; }
  save(): void {
    if (this.form.invalid || this.saving) { this.form.markAllAsTouched(); return; }
    this.saving = true; this.error = '';
    const values = this.form.getRawValue();
    const category = this.categories.find(item => item.id === Number(values['categoryId']));
    const supplier = this.suppliers.find(item => item.id === Number(values['preferredSupplierId']));
    const payload: RawMaterialInput = {
      ...values,
      category: String(category?.['name'] ?? ''),
      categoryId: Number(values['categoryId']),
      subcategoryId: values['subcategoryId'] ? Number(values['subcategoryId']) : null,
      preferredSupplier: supplier ? String(supplier['name']) : String(values['preferredSupplier'] ?? '') || null,
      preferredSupplierId: supplier?.id ?? null
    } as RawMaterialInput;
    const action = this.selected ? this.materials.update(this.selected.id, payload) : this.materials.insert(payload);
    action.subscribe({ next: result => { this.saving = false; if (result.errorCode) { this.error = result.message; return; } this.notice = result.message; this.closeEditor(); this.load(); }, error: err => { this.saving = false; this.error = err?.error?.message ?? 'Save failed.'; } });
  }
  categoryChanged(): void { this.form.controls['subcategoryId'].setValue(null); }
  supplierChanged(): void {
    const supplier = this.suppliers.find(item => item.id === Number(this.form.controls['preferredSupplierId'].value));
    this.form.controls['preferredSupplier'].setValue(supplier?.name ?? '');
  }
  get availableSubcategories(): MasterRow[] {
    const categoryId = Number(this.form.controls['categoryId'].value);
    return this.subcategories.filter(item => Number(item['categoryId']) === categoryId);
  }
  get availableSuppliers(): RawMaterialSupplierOption[] {
    return this.suppliers.filter(item => item['status'] === 'Active' || item.id === this.selected?.preferredSupplierId);
  }
  private loadClassificationOptions(): void {
    this.masters.listAll('raw-material-category').subscribe({
      next: rows => this.categories = rows.filter(row => row['status'] === 'Active'),
      error: err => this.error = err?.error?.message ?? 'Could not load raw material categories.'
    });
    this.masters.listAll('raw-material-subcategory').subscribe({
      next: rows => this.subcategories = rows.filter(row => row['status'] === 'Active'),
      error: err => this.error = err?.error?.message ?? 'Could not load raw material subcategories.'
    });
  }
  private loadEditorOptions(): void {
    this.loadClassificationOptions();
    this.materials.suppliers().subscribe({
      next: response => this.suppliers = response.data ?? [],
      error: err => this.error = err?.error?.message ?? 'Could not load suppliers.'
    });
  }
  remove(row: RawMaterial): void {
    void this.confirmations.confirm(`Archive ${row.name} (${row.code})?`).then(confirmed => {
      if (!confirmed) return;
      this.materials.delete(row.id).subscribe({ next: result => { if (result.errorCode) this.error = result.message; else { this.notice = result.message; this.load(); } }, error: err => this.error = err?.error?.message ?? 'Archive failed.' });
    });
  }
  previous(): void { if (this.pageNo > 1) { this.pageNo--; this.load(); } }
  next(): void { if (this.pageNo * this.pageSize < this.totalRecord) { this.pageNo++; this.load(); } }
  get pageCount(): number { return Math.max(1, Math.ceil(this.totalRecord / this.pageSize)); }
  get visibleEnd(): number { return Math.min(this.pageNo * this.pageSize, this.totalRecord); }
  printPage(): void { window.print(); }
  exportCsv(): void {
    const columns: Array<keyof RawMaterial> = ['code','name','category','subcategory','unit','purchaseRate','gstPercent','hsn','minimumStock','openingStock','preferredSupplier','storageLocation','status'];
    const cell = (value: unknown): string => {
      let text = String(value ?? '');
      if (/^[=+@\-]/.test(text)) text = `'${text}`;
      return `"${text.replaceAll('"', '""')}"`;
    };
    const content = [columns.join(','), ...this.rows.map(row => columns.map(column => cell(row[column])).join(','))].join('\r\n');
    const url = URL.createObjectURL(new Blob(['\uFEFF', content], { type: 'text/csv;charset=utf-8' }));
    const link = document.createElement('a'); link.href = url; link.download = 'brusherp-raw-materials.csv'; link.click(); URL.revokeObjectURL(url);
  }
}
