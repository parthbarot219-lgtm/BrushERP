import { HttpClient } from '@angular/common/http';
import { Injectable, signal } from '@angular/core';
import { Observable, catchError, map, of, tap } from 'rxjs';
import { APIURL } from '../consts/api-consts';
import { ToastService } from './toast.service';

export type PermissionAction='view'|'add'|'edit'|'delete'|'print'|'export';
export interface ModulePermission {
 moduleKey:string;canView:boolean;canAdd:boolean;canEdit:boolean;canDelete:boolean;canPrint:boolean;canExport:boolean;
}
interface MyPermissionsResponse{isAdmin:boolean;permissions:ModulePermission[]}

@Injectable({providedIn:'root'})
export class PermissionService {
 readonly isAdmin=signal(false);readonly loaded=signal(false);readonly loading=signal(false);
 private readonly permissions=signal<Map<string,ModulePermission>>(new Map());
 constructor(private readonly http:HttpClient,private readonly toast:ToastService){}
 load():Observable<boolean>{
  if(this.loaded())return of(true);
  if(!localStorage.getItem('brusherp-token')){this.setSafeFallback();return of(false);}
  this.loading.set(true);
  return this.http.get<{data:MyPermissionsResponse}>(`${APIURL}/auth/my-permissions`).pipe(
   tap(response=>{const value=response.data;const mapValue=new Map<string,ModulePermission>();for(const item of value?.permissions??[])mapValue.set(item.moduleKey,item);this.permissions.set(mapValue);this.isAdmin.set(!!value?.isAdmin);this.loaded.set(true);}),
   map(()=>true),
   catchError(()=>{this.toast.showToast('Could not load module permissions. Dashboard-only safe access has been enabled.','error');this.setSafeFallback();return of(false);}),
   tap(()=>this.loading.set(false))
  );
 }
 reload():Observable<boolean>{this.loaded.set(false);this.permissions.set(new Map());return this.load();}
 canView(key:string):boolean{return this.isAdmin()||this.permissions().get(key)?.canView===true;}
 canAdd(key:string):boolean{return this.isAdmin()||this.permissions().get(key)?.canAdd===true;}
 canEdit(key:string):boolean{return this.isAdmin()||this.permissions().get(key)?.canEdit===true;}
 canDelete(key:string):boolean{return this.isAdmin()||this.permissions().get(key)?.canDelete===true;}
 canPrint(key:string):boolean{return this.isAdmin()||this.permissions().get(key)?.canPrint===true;}
 canExport(key:string):boolean{return this.isAdmin()||this.permissions().get(key)?.canExport===true;}
 can(key:string,action:PermissionAction):boolean{if(action==='view')return this.canView(key);if(action==='add')return this.canAdd(key);if(action==='edit')return this.canEdit(key);if(action==='delete')return this.canDelete(key);if(action==='print')return this.canPrint(key);return this.canExport(key);}
 clear():void{this.permissions.set(new Map());this.isAdmin.set(false);this.loaded.set(false);this.loading.set(false);}
 private setSafeFallback():void{this.permissions.set(new Map([['dashboard',{moduleKey:'dashboard',canView:true,canAdd:false,canEdit:false,canDelete:false,canPrint:false,canExport:false}]]));this.isAdmin.set(false);this.loaded.set(true);this.loading.set(false);}
}
