using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Inventory;
using BrushERP.DataRepository.Repository.Inventory;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api/Inventory")]
[ApiController]
[Authorize]
[ModulePermission("inventory")]
public sealed class InventoryController(IInventoryRepository repository) : ControllerBase
{
    private long? UserId => long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier),out var id)?id:null;

    [HttpPost("raw-material-movements/list")]
    public async Task<IActionResult> RawMaterialMovements([FromBody] RawMaterialMovementListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetRawMaterialMovements(request));

    [HttpPost("raw-material-movements/get")]
    public async Task<IActionResult> RawMaterialMovement([FromBody] BaseIdRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetRawMaterialMovement(request));

    [HttpPost("raw-material-movements")]
    public async Task<IActionResult> PostRawMaterialMovement([FromBody] RawMaterialMovementInsertRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.PostRawMaterialMovement(request,UserId));

    [HttpPost("raw-material-stock/list")]
    public async Task<IActionResult> RawMaterialStock([FromBody] BaseListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetRawMaterialStock(request));

    [HttpPost("physical-verifications/list")]
    public async Task<IActionResult> PhysicalVerifications([FromBody] PhysicalVerificationListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetPhysicalVerifications(request));

    [HttpGet("physical-verifications/{id:long}")]
    public async Task<IActionResult> PhysicalVerification(long id) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetPhysicalVerification(new BaseIdRequest { Id=id }));

    [HttpPost("physical-verifications")]
    public async Task<IActionResult> CreatePhysicalVerification([FromBody] PhysicalVerificationInsertRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.InsertPhysicalVerification(request,UserId));

    [HttpPut("physical-verifications")]
    public async Task<IActionResult> UpdatePhysicalVerification([FromBody] PhysicalVerificationUpdateRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.UpdatePhysicalVerification(request,UserId));

    [HttpDelete("physical-verifications")]
    public async Task<IActionResult> DeletePhysicalVerification([FromBody] BaseIdRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.DeletePhysicalVerification(request,UserId));

    [HttpPost("physical-verifications/{id:long}/post")]
    public async Task<IActionResult> PostPhysicalVerification(long id) =>
        ApiResponseHelper.HandleApiResponse(await repository.PostPhysicalVerification(new BaseIdRequest { Id=id },UserId));

    [HttpPost("finished-goods-movements/list")]
    public async Task<IActionResult> FinishedGoodsMovements([FromBody] FinishedGoodsMovementListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetFinishedGoodsMovements(request));

    [HttpPost("finished-goods-movements/get")]
    public async Task<IActionResult> FinishedGoodsMovement([FromBody] BaseIdRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetFinishedGoodsMovement(request));

    [HttpPost("finished-goods-movements")]
    public async Task<IActionResult> PostFinishedGoodsMovement([FromBody] FinishedGoodsMovementInsertRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.PostFinishedGoodsMovement(request,UserId));

    [HttpPost("finished-goods-stock/list")]
    public async Task<IActionResult> FinishedGoodsStock([FromBody] BaseListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetFinishedGoodsStock(request));

    [HttpPost("barcode")]
    public async Task<IActionResult> FindBarcode([FromBody] BarcodeLookupRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.FindBarcode(request));

    [HttpPost("barcode-scan-log/list")]
    public async Task<IActionResult> BarcodeScanLogs([FromBody] BarcodeScanLogListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetBarcodeScanLogs(request));

    [HttpPost("barcode-scan-log")]
    public async Task<IActionResult> CreateBarcodeScanLog([FromBody] BarcodeScanLogInsertRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.CreateBarcodeScanLog(request,UserId));

    [HttpPost("barcode-register/list")]
    public async Task<IActionResult> BarcodeRegisters([FromBody] BarcodeRegisterListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetBarcodeRegisters(request));

    [HttpPost("barcode-register")]
    public async Task<IActionResult> CreateBarcodeRegister([FromBody] BarcodeRegisterInsertRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.CreateBarcodeRegister(request,UserId));
}
