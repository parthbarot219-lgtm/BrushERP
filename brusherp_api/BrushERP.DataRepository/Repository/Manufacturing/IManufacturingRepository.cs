using System.Text.Json;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Manufacturing;

namespace BrushERP.DataRepository.Repository.Manufacturing;

public interface IManufacturingRepository
{
 Task<ApiResponse<JsonElement>> GetPackagingConfigurations(PackagingConfigurationListRequest request);
 Task<ApiResponse<JsonElement>> CreatePackagingConfiguration(PackagingConfigurationInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetPackagingBom(PackagingBomListRequest request);
 Task<ApiResponse<JsonElement>> CreatePackagingBom(PackagingBomInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetPackingEntries(PackingEntryListRequest request);
 Task<ApiResponse<JsonElement>> CreatePackingEntry(PackingEntryInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetBomLines(BomListRequest request);
 Task<ApiResponse<JsonElement>> CreateBomLine(BomInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetProductionOrders(ProductionOrderListRequest request);
 Task<ApiResponse<JsonElement>> GetJobCards(JobCardListRequest request);
 Task<ApiResponse<JsonElement>> GetJobCardOptions();
 Task<ApiResponse<JsonElement>> CreateManualJobCard(ManualJobCardInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> CreateProductionOrder(ProductionOrderInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> ChangeProductionOrderStatus(ProductionOrderStatusRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetMaterialIssues(MaterialIssueListRequest request);
 Task<ApiResponse<JsonElement>> PostMaterialIssue(MaterialIssuePostRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetMaterialIssueAdjustments(MaterialIssueAdjustmentListRequest request);
 Task<ApiResponse<JsonElement>> CreateMaterialIssueAdjustment(MaterialIssueAdjustmentInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetProductionEntries(ProductionEntryListRequest request);
 Task<ApiResponse<JsonElement>> CreateProductionEntry(ProductionEntryInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetQualityInspections(QualityInspectionListRequest request);
 Task<ApiResponse<JsonElement>> CreateQualityInspection(QualityInspectionInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetQualityCheckpoints(QualityCheckpointListRequest request);
 Task<ApiResponse<JsonElement>> CreateQualityCheckpoint(QualityCheckpointInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetReworkEntries(ReworkListRequest request);
 Task<ApiResponse<JsonElement>> CreateReworkEntry(ReworkInsertRequest request,long? userId);
}
