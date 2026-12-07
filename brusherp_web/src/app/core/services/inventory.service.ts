import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIURL } from '../consts/api-consts';
import { ApiResponse } from './raw-material.service';

export interface InventoryPage<T> extends ApiResponse<T[]> { }
export interface PageRequest { searchValue: string; pageSize: number; pageNo: number }
export interface StockRow {
  materialId?: number; productId?: number; code: string; name: string; unit: string; minimumStock: number;
  openingStock: number; onHandQuantity: number; reservedQuantity?: number; availableQuantity?: number;
  damagedQuantity: number; storageLocation?: string; barcode?: string; supplierReturnQuantity?: number;
}
export interface RawMovement {
  id: number; materialId: number; materialCode: string; materialName: string; unit: string; movementDate: string;
  movementType: string; quantity: number; rate: number; reference: string; fromLocation: string; toLocation: string; remarks: string;
}
export interface FinishedMovement {
  id: number; productId: number; productCode: string; productName: string; unit: string; movementDate: string;
  movementType: string; quantity: number; condition: string; reference: string; barcode: string; remarks: string;
}
export interface PhysicalVerification {
  id: number; verificationDate: string; materialId: number; materialCode: string; materialName: string; unit: string;
  countedQuantity: number; bookQuantity: number | null; difference: number | null; remarks: string; isPosted: boolean; postMovementId: number | null;
}
export interface RawMovementInput { materialId: number; movementDate: string; movementType: string; quantity: number; rate: number; reference: string; fromLocation: string; toLocation: string; remarks: string }
export interface PhysicalVerificationInput { verificationDate: string; materialId: number; countedQuantity: number; remarks: string }
export interface FinishedMovementInput { productId: number; movementDate: string; movementType: string; quantity: number; condition: string; reference: string; barcode: string; remarks: string }
export interface BarcodeScanLog { id:number; scanDate:string; productId:number|null; barcode:string; action:string; quantity:number; reference:string|null; userId:number|null }
export interface BarcodeRegister { id:number; kind:string; item:string; barcode:string; remarks:string|null; createdAt:string }

@Injectable({ providedIn: 'root' })
export class InventoryService {
  constructor(private readonly http: HttpClient) { }
  private url(path: string): string { return `${APIURL}/Inventory/${path}`; }

  rawStock(request: PageRequest) { return this.http.post<InventoryPage<StockRow>>(this.url('raw-material-stock/list'), request); }
  rawMovements(request: PageRequest & { materialId?: number }) { return this.http.post<InventoryPage<RawMovement>>(this.url('raw-material-movements/list'), request); }
  postRawMovement(value: RawMovementInput) { return this.http.post<ApiResponse<unknown>>(this.url('raw-material-movements'), value); }

  verifications(request: PageRequest) { return this.http.post<InventoryPage<PhysicalVerification>>(this.url('physical-verifications/list'), request); }
  getVerification(id: number) { return this.http.get<ApiResponse<PhysicalVerification>>(this.url(`physical-verifications/${id}`)); }
  createVerification(value: PhysicalVerificationInput) { return this.http.post<ApiResponse<unknown>>(this.url('physical-verifications'), value); }
  updateVerification(id: number, value: PhysicalVerificationInput) { return this.http.put<ApiResponse<unknown>>(this.url('physical-verifications'), { id, ...value }); }
  deleteVerification(id: number) { return this.http.delete<ApiResponse<unknown>>(this.url('physical-verifications'), { body: { id } }); }
  postVerification(id: number) { return this.http.post<ApiResponse<unknown>>(this.url(`physical-verifications/${id}/post`), {}); }

  finishedGoodsStock(request: PageRequest) { return this.http.post<InventoryPage<StockRow>>(this.url('finished-goods-stock/list'), request); }
  finishedGoodsMovements(request: PageRequest & { productId?: number }) { return this.http.post<InventoryPage<FinishedMovement>>(this.url('finished-goods-movements/list'), request); }
  postFinishedGoodsMovement(value: FinishedMovementInput) { return this.http.post<ApiResponse<unknown>>(this.url('finished-goods-movements'), value); }
  findBarcode(barcode: string) { return this.http.post<ApiResponse<StockRow>>(this.url('barcode'), { barcode }); }
  barcodeScanLogs(request:PageRequest){return this.http.post<InventoryPage<BarcodeScanLog>>(this.url('barcode-scan-log/list'),request);}
  createBarcodeScanLog(value:{scanDate:string;productId:number|null;barcode:string;action:string;quantity:number;reference:string|null}){return this.http.post<ApiResponse<unknown>>(this.url('barcode-scan-log'),value);}
  barcodeRegisters(request:PageRequest){return this.http.post<InventoryPage<BarcodeRegister>>(this.url('barcode-register/list'),request);}
  createBarcodeRegister(value:{kind:string;item:string;barcode:string;remarks:string|null}){return this.http.post<ApiResponse<unknown>>(this.url('barcode-register'),value);}
}
