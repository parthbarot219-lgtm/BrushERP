import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { APIURL } from '../consts/api-consts';
import { ApiResponse } from './raw-material.service';
import { PageRequest } from './inventory.service';

export interface BomLine { id:number; productId:number; productCode:string; productName:string; version:string; materialId:number; materialCode:string; materialName:string; unit:string; quantityPerPiece:number; wastagePercent:number; labourPerPiece:number; effectiveDate:string }
export interface ProductionOrder { id:number; orderDate:string; productId:number; productCode:string; productName:string; size:string|null; quantity:number; bomVersion:string; plannedStart:string; expectedCompletion:string; workerId:number|null; workerName:string|null; status:string; remarks:string|null }
export interface JobCard { id:number; productionOrderId:number; workerId:number|null; workerName:string|null; startTime:string|null; completionTime:string|null; status:string; creationType:'Manual'|'Automatic'; remarks:string|null; orderDate:string; productCode:string; productName:string; size:string|null; quantity:number; bomVersion:string; plannedStart:string; expectedCompletion:string }
export interface JobCardOptions { products:Array<{id:number;code:string;name:string;size:string|null}>; workers:Array<{id:number;name:string}>; bomVersions:Array<{productId:number;version:string;effectiveDate:string}> }
export interface PackagingConfiguration { id:number; productId:number; productCode:string; productName:string; configurationName:string; customerId:number|null; customerName:string|null; individualPackType:string; piecesPerBox:number; boxesPerCarton:number; status:string }
export interface PackagingBomLine { id:number; configurationId:number; configurationName:string; productName:string; materialId:number; materialCode:string; materialName:string; unit:string; level:string; quantityPerUnit:number; wastagePercent:number }
export interface PackingEntry { id:number; entryDate:string; configurationId:number; configurationName:string; productId:number; productCode:string; productName:string; piecesPacked:number; boxesPacked:number; cartonsPacked:number; workerId:number|null; workerName:string|null; remarks:string|null; materials:{materialId:number;materialCode:string;materialName:string;consumedQuantity:number;movementId:number}[] }
export interface MaterialIssue { id:number; productionOrderId:number; materialId:number; materialCode:string; materialName:string; unit:string; issueDate:string; requiredQuantity:number; issuedQuantity:number; returnedQuantity:number; wastageQuantity:number; movementId:number }
export interface MaterialIssueAdjustment { id:number; materialIssueId:number; adjustmentDate:string; returnedQuantity:number; wastageQuantity:number; movementId:number|null; remarks:string|null }
export interface ProductionEntry { id:number; productionOrderId:number; entryDate:string; workerId:number|null; workerName:string|null; productId:number; productName:string; producedQuantity:number; acceptedQuantity:number; wastageQuantity:number; labourCharges:number; remarks:string|null }
export interface QualityInspection { id:number; productionOrderId:number; inspectionDate:string; inspector:string; productId:number; productName:string; inspectedQuantity:number; passedQuantity:number; reworkQuantity:number; rejectedQuantity:number; remarks:string|null; movementId:number|null; reworkedOkQuantity:number; failedReworkQuantity:number; pendingReworkQuantity:number }
export interface QualityCheckpoint { id:number; qualityInspectionId:number; checkpointName:string; result:string; defectQuantity:number; remarks:string|null; createdAt:string }
export interface ReworkEntry { id:number; qualityInspectionId:number; entryDate:string; reworkedOkQuantity:number; failedQuantity:number; remarks:string|null; movementId:number|null }

@Injectable({providedIn:'root'})
export class ManufacturingService {
 constructor(private readonly http:HttpClient){}
 private url(path:string):string{return `${APIURL}/Manufacturing/${path}`;}
 bomLines(request:PageRequest){return this.http.post<ApiResponse<BomLine[]>>(this.url('bom/list'),request);}
 createBomLine(value:Omit<BomLine,'id'|'productCode'|'productName'|'materialCode'|'materialName'|'unit'>){return this.http.post<ApiResponse<unknown>>(this.url('bom'),value);}
 productionOrders(request:PageRequest){return this.http.post<ApiResponse<ProductionOrder[]>>(this.url('production-orders/list'),request);}
 jobCards(request:PageRequest){return this.http.post<ApiResponse<JobCard[]>>(this.url('job-cards/list'),request);}
 jobCardOptions(){return this.http.get<ApiResponse<JobCardOptions>>(this.url('job-cards/options'));}
 createManualJobCard(value:{orderDate:string;productId:number;size:string|null;quantity:number;bomVersion:string;plannedStart:string;expectedCompletion:string;workerId:number|null;remarks:string|null}){return this.http.post<ApiResponse<unknown>>(this.url('job-cards/manual'),value);}
 packagingConfigurations(request:PageRequest){return this.http.post<ApiResponse<PackagingConfiguration[]>>(this.url('packaging-configurations/list'),request);}
 createPackagingConfiguration(value:{productId:number;configurationName:string;customerId:number|null;individualPackType:string;piecesPerBox:number;boxesPerCarton:number}){return this.http.post<ApiResponse<unknown>>(this.url('packaging-configurations'),value);}
 packagingBom(request:PageRequest){return this.http.post<ApiResponse<PackagingBomLine[]>>(this.url('packaging-bom/list'),request);}
 createPackagingBom(value:{configurationId:number;materialId:number;level:string;quantityPerUnit:number;wastagePercent:number}){return this.http.post<ApiResponse<unknown>>(this.url('packaging-bom'),value);}
 packingEntries(request:PageRequest){return this.http.post<ApiResponse<PackingEntry[]>>(this.url('packing-entries/list'),request);}
 createPackingEntry(value:{entryDate:string;configurationId:number;piecesPacked:number;workerId:number|null;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('packing-entries'),value);}
 createProductionOrder(value:{orderDate:string;productId:number;size:string;quantity:number;bomVersion:string;plannedStart:string;expectedCompletion:string;workerId:number|null;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('production-orders'),value);}
 productionOrderStatus(id:number,status:'Approved'|'Cancelled'){return this.http.put<ApiResponse<unknown>>(this.url('production-orders/status'),{id,status});}
 postMaterialIssue(productionOrderId:number,issueDate:string){return this.http.post<ApiResponse<unknown>>(this.url('material-issues'),{productionOrderId,issueDate});}
 materialIssues(productionOrderId:number){return this.http.post<ApiResponse<MaterialIssue[]>>(this.url('material-issues/list'),{productionOrderId});}
 materialIssueAdjustments(materialIssueId:number){return this.http.post<ApiResponse<MaterialIssueAdjustment[]>>(this.url('material-issues/adjustments/list'),{materialIssueId});}
 createMaterialIssueAdjustment(value:{materialIssueId:number;adjustmentDate:string;returnedQuantity:number;wastageQuantity:number;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('material-issues/adjustments'),value);}
 productionEntries(request:PageRequest){return this.http.post<ApiResponse<ProductionEntry[]>>(this.url('production-entries/list'),request);}
 createProductionEntry(value:{productionOrderId:number;entryDate:string;workerId:number|null;producedQuantity:number;acceptedQuantity:number;wastageQuantity:number;labourCharges:number;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('production-entries'),value);}
 qualityInspections(request:PageRequest){return this.http.post<ApiResponse<QualityInspection[]>>(this.url('quality-inspections/list'),request);}
 createQualityInspection(value:{productionOrderId:number;inspectionDate:string;inspector:string;inspectedQuantity:number;passedQuantity:number;reworkQuantity:number;rejectedQuantity:number;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('quality-inspections'),value);}
 qualityCheckpoints(qualityInspectionId:number){return this.http.post<ApiResponse<QualityCheckpoint[]>>(this.url('quality-checkpoints/list'),{qualityInspectionId});}
 createQualityCheckpoint(value:{qualityInspectionId:number;checkpointName:string;result:string;defectQuantity:number;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('quality-checkpoints'),value);}
 reworkEntries(qualityInspectionId:number){return this.http.post<ApiResponse<ReworkEntry[]>>(this.url('rework/list'),{qualityInspectionId});}
 createReworkEntry(value:{qualityInspectionId:number;entryDate:string;reworkedOkQuantity:number;failedQuantity:number;remarks:string}){return this.http.post<ApiResponse<unknown>>(this.url('rework'),value);}
}
