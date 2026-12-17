import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIURL } from '../consts/api-consts';
import { ApiResponse } from './raw-material.service';
import { EMPTY, expand, reduce } from 'rxjs';

export type MasterRow = Record<string, unknown> & { id: number };
export interface MasterPageResponse extends ApiResponse<MasterRow[]> { }
export interface BrushERPRole { id:number; name:string; isAdmin:boolean; isActive:boolean }
export interface RolePermissionRow { roleId:number; roleName:string; isAdmin:boolean; moduleKey:string; canView:boolean; canAdd:boolean; canEdit:boolean; canDelete:boolean; canPrint:boolean; canExport:boolean }
export interface RolePresetRow { presetName:string; moduleKey:string; canView:boolean; canAdd:boolean; canEdit:boolean; canDelete:boolean; canPrint:boolean; canExport:boolean }

@Injectable({ providedIn: 'root' })
export class CoreMasterService {
  constructor(private readonly http: HttpClient) { }
  private url(entity: string, action: string): string { return `${APIURL}/MasterData/${encodeURIComponent(entity)}/${action}`; }
  list(entity: string, request: { searchValue: string; sortColumn: string; sortDirection: string; pageSize: number; pageNo: number }) {
    return this.http.post<MasterPageResponse>(this.url(entity, 'GetAll'), request);
  }
  listAll(entity: string) {
    const request = (pageNo: number) => this.list(entity, { searchValue: '', sortColumn: 'Name', sortDirection: 'ASC', pageSize: 200, pageNo });
    return request(1).pipe(
      expand(page => page.pageNumber < page.totalPage ? request(page.pageNumber + 1) : EMPTY),
      reduce((rows, page) => rows.concat(page.data ?? []), [] as MasterRow[])
    );
  }
  insert(entity: string, data: Record<string, unknown>) { return this.http.post<ApiResponse<unknown>>(this.url(entity, 'Insert'), { data }); }
  update(entity: string, id: number, data: Record<string, unknown>) { return this.http.put<ApiResponse<unknown>>(this.url(entity, 'Update'), { id, data }); }
  delete(entity: string, id: number) { return this.http.delete<ApiResponse<unknown>>(this.url(entity, 'Delete'), { body: { id } }); }
  roles(){return this.http.get<ApiResponse<BrushERPRole[]>>(`${APIURL}/roles`);}
  createRole(name:string){return this.http.post<ApiResponse<unknown>>(`${APIURL}/roles`,{name});}
  updateRole(id:number,name:string,isActive:boolean){return this.http.put<ApiResponse<unknown>>(`${APIURL}/roles`,{id,name,isActive});}
  rolePermissions(id:number){return this.http.get<ApiResponse<RolePermissionRow[]>>(`${APIURL}/roles/${id}/permissions`);}
  saveRolePermissions(id:number,permissions:RolePermissionRow[]){return this.http.put<ApiResponse<unknown>>(`${APIURL}/roles/${id}/permissions`,{permissions:permissions.map(p=>({moduleKey:p.moduleKey,canView:p.canView,canAdd:p.canAdd,canEdit:p.canEdit,canDelete:p.canDelete,canPrint:p.canPrint,canExport:p.canExport}))});}
  rolePresets(){return this.http.get<ApiResponse<RolePresetRow[]>>(`${APIURL}/roles/presets`);}
}
