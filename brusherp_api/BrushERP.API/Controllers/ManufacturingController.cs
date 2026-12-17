using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Manufacturing;
using BrushERP.DataRepository.Repository.Manufacturing;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api/Manufacturing")]
[ApiController]
[Authorize]
[ModulePermission("manufacturing")]
public sealed class ManufacturingController(IManufacturingRepository repository):ControllerBase
{
 private long? UserId=>long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier),out var id)?id:null;
 [HttpPost("packaging-configurations/list")] public async Task<IActionResult> PackagingConfigurations([FromBody]PackagingConfigurationListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetPackagingConfigurations(r));
 [HttpPost("packaging-configurations")] public async Task<IActionResult> CreatePackagingConfiguration([FromBody]PackagingConfigurationInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreatePackagingConfiguration(r,UserId));
 [HttpPost("packaging-bom/list")] public async Task<IActionResult> PackagingBom([FromBody]PackagingBomListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetPackagingBom(r));
 [HttpPost("packaging-bom")] public async Task<IActionResult> CreatePackagingBom([FromBody]PackagingBomInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreatePackagingBom(r,UserId));
 [HttpPost("packing-entries/list")] public async Task<IActionResult> PackingEntries([FromBody]PackingEntryListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetPackingEntries(r));
 [HttpPost("packing-entries")] public async Task<IActionResult> CreatePackingEntry([FromBody]PackingEntryInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreatePackingEntry(r,UserId));
 [HttpPost("bom/list")] public async Task<IActionResult> BomLines([FromBody]BomListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetBomLines(r));
 [HttpPost("bom")] public async Task<IActionResult> CreateBomLine([FromBody]BomInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateBomLine(r,UserId));
 [HttpPost("production-orders/list")] public async Task<IActionResult> ProductionOrders([FromBody]ProductionOrderListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetProductionOrders(r));
 [HttpPost("job-cards/list")] public async Task<IActionResult> JobCards([FromBody]JobCardListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetJobCards(r));
 [HttpGet("job-cards/options")] public async Task<IActionResult> JobCardOptions()=>ApiResponseHelper.HandleApiResponse(await repository.GetJobCardOptions());
 [HttpPost("job-cards/manual")] public async Task<IActionResult> CreateManualJobCard([FromBody]ManualJobCardInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateManualJobCard(r,UserId));
 [HttpPost("production-orders")] public async Task<IActionResult> CreateProductionOrder([FromBody]ProductionOrderInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateProductionOrder(r,UserId));
 [HttpPut("production-orders/status")] public async Task<IActionResult> ProductionOrderStatus([FromBody]ProductionOrderStatusRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ChangeProductionOrderStatus(r,UserId));
 [HttpPost("material-issues/list")] public async Task<IActionResult> MaterialIssues([FromBody]MaterialIssueListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetMaterialIssues(r));
 [HttpPost("material-issues")] public async Task<IActionResult> PostMaterialIssue([FromBody]MaterialIssuePostRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.PostMaterialIssue(r,UserId));
 [HttpPost("material-issues/adjustments/list")] public async Task<IActionResult> MaterialIssueAdjustments([FromBody]MaterialIssueAdjustmentListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetMaterialIssueAdjustments(r));
 [HttpPost("material-issues/adjustments")] public async Task<IActionResult> CreateMaterialIssueAdjustment([FromBody]MaterialIssueAdjustmentInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateMaterialIssueAdjustment(r,UserId));
 [HttpPost("production-entries/list")] public async Task<IActionResult> ProductionEntries([FromBody]ProductionEntryListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetProductionEntries(r));
 [HttpPost("production-entries")] public async Task<IActionResult> CreateProductionEntry([FromBody]ProductionEntryInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateProductionEntry(r,UserId));
 [HttpPost("quality-inspections/list")] public async Task<IActionResult> QualityInspections([FromBody]QualityInspectionListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetQualityInspections(r));
 [HttpPost("quality-inspections")] public async Task<IActionResult> CreateQualityInspection([FromBody]QualityInspectionInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateQualityInspection(r,UserId));
 [HttpPost("quality-checkpoints/list")] public async Task<IActionResult> QualityCheckpoints([FromBody]QualityCheckpointListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetQualityCheckpoints(r));
 [HttpPost("quality-checkpoints")] public async Task<IActionResult> CreateQualityCheckpoint([FromBody]QualityCheckpointInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateQualityCheckpoint(r,UserId));
 [HttpPost("rework/list")] public async Task<IActionResult> ReworkEntries([FromBody]ReworkListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetReworkEntries(r));
 [HttpPost("rework")] public async Task<IActionResult> CreateReworkEntry([FromBody]ReworkInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateReworkEntry(r,UserId));
}
