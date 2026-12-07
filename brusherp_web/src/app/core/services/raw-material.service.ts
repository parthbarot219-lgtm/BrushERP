import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIEndPoint } from '../consts/api-consts';

export interface ApiResponse<T> {
  message: string; status: number; data: T; totalPage: number; pageSize: number;
  pageNumber: number; totalRecord: number; returnId?: number; errorCode: number;
}

export interface RawMaterial {
  id: number; code: string; name: string; category: string; unit: string;
  purchaseRate: number; gstPercent: number; hsn: string | null; minimumStock: number;
  openingStock: number; preferredSupplier: string | null; storageLocation: string | null;
  status: 'Active' | 'Inactive'; createdAt: string; updatedAt: string | null;
}

export type RawMaterialInput = Omit<RawMaterial, 'id' | 'createdAt' | 'updatedAt'>;

@Injectable({ providedIn: 'root' })
export class RawMaterialService {
  constructor(private readonly http: HttpClient) {}

  list(request: { searchValue: string; sortColumn: string; sortDirection: string; pageSize: number; pageNo: number }) {
    return this.http.post<ApiResponse<RawMaterial[]>>(APIEndPoint.rawMaterial.getAll, request);
  }
  get(id: number) { return this.http.post<ApiResponse<RawMaterial>>(APIEndPoint.rawMaterial.getById, { id }); }
  insert(value: RawMaterialInput) { return this.http.post<ApiResponse<null>>(APIEndPoint.rawMaterial.insert, value); }
  update(id: number, value: RawMaterialInput) { return this.http.put<ApiResponse<null>>(APIEndPoint.rawMaterial.update, { id, ...value }); }
  delete(id: number) { return this.http.delete<ApiResponse<null>>(APIEndPoint.rawMaterial.delete, { body: { id } }); }
}
