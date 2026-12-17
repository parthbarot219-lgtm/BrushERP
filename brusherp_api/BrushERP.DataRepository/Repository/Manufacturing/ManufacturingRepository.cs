using System.Data;
using System.Text.Json;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Manufacturing;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.Manufacturing;

public sealed class ManufacturingRepository:IManufacturingRepository
{
 private static JsonElement Json(string? text){using var d=JsonDocument.Parse(string.IsNullOrWhiteSpace(text)?"null":text);return d.RootElement.Clone();}
 private static DynamicParameters Output(object? values=null,bool id=false){var p=new DynamicParameters(values);if(id)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);return p;}
 private static async Task<ApiResponse<JsonElement>> List(string procedure,object values,int page,int size)
 {var p=Output(values);p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(procedure,p,commandType:CommandType.StoredProcedure);var n=p.Get<long>("TotalRecord");return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(n/(double)size),size,page,n);}
 private static async Task<ApiResponse<JsonElement>> Mutate(string procedure,DynamicParameters p,bool id=true)
 {if(id)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(procedure,p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),Json("null"),ReturnId:id?p.Get<long?>("ReturnId"):null,ErrorCode:ok?0:1);}
 public Task<ApiResponse<JsonElement>> GetPackagingConfigurations(PackagingConfigurationListRequest r)=>List("dbo.USP_PACKAGINGCONFIGURATION_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public Task<ApiResponse<JsonElement>> CreatePackagingConfiguration(PackagingConfigurationInsertRequest r,long? u)=>Mutate("dbo.USP_PACKAGINGCONFIGURATION_INSERT",Output(new{r.ProductId,r.ConfigurationName,r.CustomerId,r.IndividualPackType,r.PiecesPerBox,r.BoxesPerCarton,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetPackagingBom(PackagingBomListRequest r)=>List("dbo.USP_PACKAGINGBOM_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public Task<ApiResponse<JsonElement>> CreatePackagingBom(PackagingBomInsertRequest r,long? u)=>Mutate("dbo.USP_PACKAGINGBOM_INSERT",Output(new{r.ConfigurationId,r.MaterialId,r.Level,r.QuantityPerUnit,r.WastagePercent,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetPackingEntries(PackingEntryListRequest r)=>List("dbo.USP_PACKINGENTRY_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public Task<ApiResponse<JsonElement>> CreatePackingEntry(PackingEntryInsertRequest r,long? u)=>Mutate("dbo.USP_PACKINGENTRY_INSERT",Output(new{r.EntryDate,r.ConfigurationId,r.PiecesPacked,r.WorkerId,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetBomLines(BomListRequest r)=>List("dbo.USP_BOM_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public Task<ApiResponse<JsonElement>> CreateBomLine(BomInsertRequest r,long? u)=>Mutate("dbo.USP_BOM_INSERT",Output(new{r.ProductId,r.Version,r.MaterialId,r.QuantityPerPiece,r.WastagePercent,r.LabourPerPiece,r.EffectiveDate,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetProductionOrders(ProductionOrderListRequest r)=>List("dbo.USP_PRODUCTIONORDER_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public Task<ApiResponse<JsonElement>> GetJobCards(JobCardListRequest r)=>List("dbo.USP_JOBCARD_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public async Task<ApiResponse<JsonElement>> GetJobCardOptions()
 {var p=Output();p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync("dbo.USP_JOBCARD_OPTIONS",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:500),Json(p.Get<string>("ResultJson")),ErrorCode:ok?0:1);}
 public Task<ApiResponse<JsonElement>> CreateManualJobCard(ManualJobCardInsertRequest r,long? u)=>Mutate("dbo.USP_JOBCARD_CREATE_MANUAL",Output(new{r.OrderDate,r.ProductId,r.Size,r.Quantity,r.BomVersion,r.PlannedStart,r.ExpectedCompletion,r.WorkerId,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> CreateProductionOrder(ProductionOrderInsertRequest r,long? u)=>Mutate("dbo.USP_PRODUCTIONORDER_INSERT",Output(new{r.OrderDate,r.ProductId,r.Size,r.Quantity,r.BomVersion,r.PlannedStart,r.ExpectedCompletion,r.WorkerId,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> ChangeProductionOrderStatus(ProductionOrderStatusRequest r,long? u)=>Mutate("dbo.USP_PRODUCTIONORDER_STATUS",Output(new{r.Id,r.Status,UserId=u}),false);
 public async Task<ApiResponse<JsonElement>> GetMaterialIssues(MaterialIssueListRequest r)
 {var p=Output(new{r.ProductionOrderId});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync("dbo.USP_MATERIALISSUE_LIST",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),Json(p.Get<string>("ResultJson")),ErrorCode:ok?0:1);}
 public Task<ApiResponse<JsonElement>> PostMaterialIssue(MaterialIssuePostRequest r,long? u)=>Mutate("dbo.USP_MATERIALISSUE_POST",Output(new{r.ProductionOrderId,r.IssueDate,UserId=u}));
 public async Task<ApiResponse<JsonElement>> GetMaterialIssueAdjustments(MaterialIssueAdjustmentListRequest r)
 {var p=Output(new{r.MaterialIssueId});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync("dbo.USP_MATERIALISSUE_ADJUSTMENT_LIST",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),Json(p.Get<string>("ResultJson")),ErrorCode:ok?0:1);}
 public Task<ApiResponse<JsonElement>> CreateMaterialIssueAdjustment(MaterialIssueAdjustmentInsertRequest r,long? u)=>Mutate("dbo.USP_MATERIALISSUE_ADJUSTMENT_INSERT",Output(new{r.MaterialIssueId,r.AdjustmentDate,r.ReturnedQuantity,r.WastageQuantity,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetProductionEntries(ProductionEntryListRequest r)=>List("dbo.USP_PRODUCTIONENTRY_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public Task<ApiResponse<JsonElement>> CreateProductionEntry(ProductionEntryInsertRequest r,long? u)=>Mutate("dbo.USP_PRODUCTIONENTRY_INSERT",Output(new{r.ProductionOrderId,r.EntryDate,r.WorkerId,r.ProducedQuantity,r.AcceptedQuantity,r.WastageQuantity,r.LabourCharges,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetQualityInspections(QualityInspectionListRequest r)=>List("dbo.USP_QUALITYINSPECTION_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
 public Task<ApiResponse<JsonElement>> CreateQualityInspection(QualityInspectionInsertRequest r,long? u)=>Mutate("dbo.USP_QUALITYINSPECTION_INSERT",Output(new{r.ProductionOrderId,r.InspectionDate,r.Inspector,r.InspectedQuantity,r.PassedQuantity,r.ReworkQuantity,r.RejectedQuantity,r.Remarks,UserId=u}));
 public async Task<ApiResponse<JsonElement>> GetQualityCheckpoints(QualityCheckpointListRequest r)
 {var p=Output(new{r.QualityInspectionId});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync("dbo.USP_QUALITYCHECKPOINT_LIST",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),Json(p.Get<string>("ResultJson")),ErrorCode:ok?0:1);}
 public Task<ApiResponse<JsonElement>> CreateQualityCheckpoint(QualityCheckpointInsertRequest r,long? u)=>Mutate("dbo.USP_QUALITYCHECKPOINT_INSERT",Output(new{r.QualityInspectionId,r.CheckpointName,r.Result,r.DefectQuantity,r.Remarks,UserId=u}));
 public async Task<ApiResponse<JsonElement>> GetReworkEntries(ReworkListRequest r)
 {var p=Output(new{r.QualityInspectionId});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync("dbo.USP_REWORKENTRY_LIST",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),Json(p.Get<string>("ResultJson")),ErrorCode:ok?0:1);}
 public Task<ApiResponse<JsonElement>> CreateReworkEntry(ReworkInsertRequest r,long? u)=>Mutate("dbo.USP_REWORKENTRY_INSERT",Output(new{r.QualityInspectionId,r.EntryDate,r.ReworkedOkQuantity,r.FailedQuantity,r.Remarks,UserId=u}));
}
