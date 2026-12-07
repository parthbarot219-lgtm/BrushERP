import { HttpInterceptorFn, HttpResponse } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, finalize, tap, throwError } from 'rxjs';
import { PageChangeDetectionService } from '../services/page-change-detection.service';
import { ToastService } from '../services/toast.service';

function messageFrom(value: unknown): string | undefined {
  if (typeof value !== 'object' || value === null || !('message' in value)) return undefined;
  return typeof value.message === 'string' && value.message.trim() ? value.message : undefined;
}

export const authInterceptor: HttpInterceptorFn = (request, next) => {
  const pageChangeDetection = inject(PageChangeDetectionService);
  const toasts = inject(ToastService);
  const token = localStorage.getItem('brusherp-token');
  const isReadRequest = /\/(?:list(?:\/|$)|getall[^/]*|getbyid[^/]*|report(?:\/|$)|barcode(?:\/|$)|financial-statements(?:\/|$)|trial-balance(?:\/|$))/i.test(request.url);
  const shouldNotifySuccess = request.method !== 'GET' && !isReadRequest;

  return next(token ? request.clone({ setHeaders: { Authorization: `Bearer ${token}` } }) : request)
    .pipe(
      tap(event => {
        if (!shouldNotifySuccess || !(event instanceof HttpResponse)) return;
        const responseMessage = messageFrom(event.body);
        const errorCode = typeof event.body === 'object' && event.body !== null && 'errorCode' in event.body
          ? Number(event.body.errorCode)
          : 0;
        if (errorCode <= 0) toasts.showToast(responseMessage ?? 'Action completed successfully.');
      }),
      catchError(error=>{
        if(error?.status===403)toasts.showToast(error?.error?.message??'You do not have access to this action.','error');
        return throwError(()=>error);
      }),
      finalize(() => pageChangeDetection.markPagesForCheck())
    );
};
