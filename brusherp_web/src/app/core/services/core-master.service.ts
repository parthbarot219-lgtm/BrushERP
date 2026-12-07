import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIURL } from '../consts/api-consts';
import { ApiResponse } from './raw-material.service';

export type MasterRow = Record<string, unknown> & { id: number };
export interface MasterPageResponse extends ApiResponse<MasterRow[]> { }

@Injectable({ providedIn: 'root' })
export class CoreMasterService {
  constructor(private readonly http: HttpClient) { }
  private url(entity: string, action: string): string { return `${APIURL}/MasterData/${encodeURIComponent(entity)}/${action}`; }
  list(entity: string, request: { searchValue: string; sortColumn: string; sortDirection: string; pageSize: number; pageNo: number }) {
    return this.http.post<MasterPageResponse>(this.url(entity, 'GetAll'), request);
  }
  insert(entity: string, data: Record<string, unknown>) { return this.http.post<ApiResponse<unknown>>(this.url(entity, 'Insert'), { data }); }
  update(entity: string, id: number, data: Record<string, unknown>) { return this.http.put<ApiResponse<unknown>>(this.url(entity, 'Update'), { id, data }); }
  delete(entity: string, id: number) { return this.http.delete<ApiResponse<unknown>>(this.url(entity, 'Delete'), { body: { id } }); }
}
