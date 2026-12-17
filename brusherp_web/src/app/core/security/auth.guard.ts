import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { map } from 'rxjs';
import { PermissionService } from '../services/permission.service';
import { ToastService } from '../services/toast.service';

export const authGuard: CanActivateFn = (route,state) => {
  if (!localStorage.getItem('brusherp-token')) return inject(Router).createUrlTree(['/login']);
  const permissions=inject(PermissionService);
  const toasts=inject(ToastService);
  return permissions.load().pipe(map(()=>{
    const path=(state.url.split('?')[0].replace(/^\//,''));
    const key=String(route.data?.['module']??moduleKeyForPath(path));
    if(!key||permissions.canView(key))return true;
    toasts.showToast('You do not have access to this module.','warning');
    return inject(Router).createUrlTree(['/dashboard']);
  }));
};

export function moduleKeyForPath(path:string):string{
 const route=path.replace(/^\/+/,'').split('/')[0];
 const mapping:Record<string,string>={
  dashboard:'dashboard',company:'company','company-branch':'company','raw-material-master':'raw-material-master','raw-material-categories':'raw-material-master','raw-material-subcategories':'raw-material-master','finished-product-master':'finished-product-master','final-product-categories':'finished-product-master','final-product-subcategories':'finished-product-master',
  suppliers:'suppliers','dealers-customers':'dealers-customers',workers:'workers','chart-of-accounts':'chart-of-accounts',
  'raw-material-stock':'raw-material-stock','physical-verification':'physical-verification','finished-goods':'finished-goods',barcodes:'barcodes','barcode-management':'barcode-management',
  'purchase-requisition':'purchase-requisition',purchase:'purchase',grn:'grn','purchase-invoice':'purchase-invoice','purchase-return':'purchase-return','supplier-payment':'supplier-payment',
  bom:'bom',production:'production','job-cards':'job-cards','material-issue':'material-issue','production-entry':'production-entry','quality-control':'quality-control','quality-checkpoint':'quality-checkpoint',rework:'rework',
  'packaging-configuration':'packaging-configuration','packaging-bom':'packaging-bom','packing-entry':'packing-entry',attendance:'attendance','worker-payments':'worker-payments',
  'sales-quotation':'sales-quotation','sales-order':'sales-order','sales-invoice':'sales-invoice','pos':'pos','pos-billing':'pos','dispatch':'dispatch','delivery-challan':'dispatch',
  receipt:'receipt','sales-return':'sales-return','dealer-price-list':'dealer-price-list','payment-follow-up':'payment-follow-up','dealer-portal':'dealer-portal',
  vouchers:'vouchers',ledger:'ledger','trial-balance':'trial-balance','cash-book':'cash-book','bank-book':'bank-book','financial-statements':'financial-statements',
  gst:'gst','gst-maintenance':'gst-maintenance',expenses:'expenses',reports:'reports','users-roles':'users-roles',notifications:'notifications','backup-audit':'backup-audit'
 };
 return mapping[route]??'';
}
