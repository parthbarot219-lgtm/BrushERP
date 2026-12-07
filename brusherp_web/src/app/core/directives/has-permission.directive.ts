import { Directive, Input, TemplateRef, ViewContainerRef, effect, inject } from '@angular/core';
import { PermissionAction, PermissionService } from '../services/permission.service';

@Directive({selector:'[hasPermission]',standalone:true})
export class HasPermissionDirective {
 private key='';
 private action:PermissionAction='view';
 private readonly permissions=inject(PermissionService);
 private readonly template=inject(TemplateRef<unknown>);
 private readonly view=inject(ViewContainerRef);

 @Input({required:true}) set hasPermission(value:string|[string,PermissionAction]){
  if(Array.isArray(value)){this.key=value[0];this.action=value[1];}else{this.key=value;this.action='view';}
  this.update();
 }

 constructor(){effect(()=>{this.permissions.loaded();this.permissions.isAdmin();this.update();});}
 private update():void{this.view.clear();if(this.key&&this.permissions.can(this.key,this.action))this.view.createEmbeddedView(this.template);}
}
