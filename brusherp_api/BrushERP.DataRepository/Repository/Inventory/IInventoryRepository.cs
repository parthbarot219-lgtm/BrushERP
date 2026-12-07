using System.Text.Json;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Inventory;

namespace BrushERP.DataRepository.Repository.Inventory;

public interface IInventoryRepository
{
    Task<ApiResponse<JsonElement>> GetRawMaterialMovements(RawMaterialMovementListRequest request);
    Task<ApiResponse<JsonElement>> GetRawMaterialMovement(BaseIdRequest request);
    Task<ApiResponse<JsonElement>> PostRawMaterialMovement(RawMaterialMovementInsertRequest request, long? userId);
    Task<ApiResponse<JsonElement>> GetRawMaterialStock(BaseListRequest request);
    Task<ApiResponse<JsonElement>> GetPhysicalVerifications(PhysicalVerificationListRequest request);
    Task<ApiResponse<JsonElement>> GetPhysicalVerification(BaseIdRequest request);
    Task<ApiResponse<JsonElement>> InsertPhysicalVerification(PhysicalVerificationInsertRequest request, long? userId);
    Task<ApiResponse<JsonElement>> UpdatePhysicalVerification(PhysicalVerificationUpdateRequest request, long? userId);
    Task<ApiResponse<JsonElement>> DeletePhysicalVerification(BaseIdRequest request, long? userId);
    Task<ApiResponse<JsonElement>> PostPhysicalVerification(BaseIdRequest request, long? userId);
    Task<ApiResponse<JsonElement>> GetFinishedGoodsMovements(FinishedGoodsMovementListRequest request);
    Task<ApiResponse<JsonElement>> GetFinishedGoodsMovement(BaseIdRequest request);
    Task<ApiResponse<JsonElement>> PostFinishedGoodsMovement(FinishedGoodsMovementInsertRequest request, long? userId);
    Task<ApiResponse<JsonElement>> GetFinishedGoodsStock(BaseListRequest request);
    Task<ApiResponse<JsonElement>> FindBarcode(BarcodeLookupRequest request);
    Task<ApiResponse<JsonElement>> GetBarcodeScanLogs(BarcodeScanLogListRequest request);
    Task<ApiResponse<JsonElement>> CreateBarcodeScanLog(BarcodeScanLogInsertRequest request,long? userId);
    Task<ApiResponse<JsonElement>> GetBarcodeRegisters(BarcodeRegisterListRequest request);
    Task<ApiResponse<JsonElement>> CreateBarcodeRegister(BarcodeRegisterInsertRequest request,long? userId);
}
