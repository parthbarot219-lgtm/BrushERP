import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { map } from 'rxjs';
import { PermissionService } from '../services/permission.service';
import { ToastService } from '../services/toast.service';

export const permissionGuard:CanActivateFn=(route)=>{
  const permissions=inject(PermissionService);
  const router=inject(Router);
  const toasts=inject(ToastService);
  return permissions.load().pipe(map(()=>{
    const moduleKey=String(route.data?.['module']??'');
    if(!moduleKey||permissions.canView(moduleKey))return true;
    toasts.showToast('You do not have access to this module.','warning');
    return router.createUrlTree(['/dashboard']);
  }));
};
