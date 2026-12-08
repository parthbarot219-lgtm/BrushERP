using System.Data;
using System.Text.Json;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Inventory;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.Inventory;

public sealed class InventoryRepository : IInventoryRepository
{
    private static readonly JsonElement NullJson = ReadJson("null");
    private static JsonElement ReadJson(string? value) { using var d=JsonDocument.Parse(string.IsNullOrWhiteSpace(value)?"null":value); return d.RootElement.Clone(); }
    private static ApiResponse<JsonElement> Error(string message, short status=400) => new(message,status,NullJson,ErrorCode:status);

    private static DynamicParameters Outputs(object? values=null, bool returnId=false)
    {
        var p=new DynamicParameters(values);
        if(returnId) p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);
        p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);
        p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);
        return p;
    }

    private static async Task<ApiResponse<JsonElement>> List(string procedure, DynamicParameters p, BaseListRequest request)
    {
        await using var db=DBConnection.CreateConnection();
        p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);
        p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);
        p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);
        p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);
        await db.ExecuteAsync(procedure,p,commandType:CommandType.StoredProcedure);
        var total=p.Get<long>("TotalRecord");
        return new(p.Get<string>("Message"),200,ReadJson(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)request.PageSize),request.PageSize,request.PageNo,total);
    }

    private static async Task<ApiResponse<JsonElement>> Get(string procedure, object values)
    {
        await using var db=DBConnection.CreateConnection(); var p=Outputs(values);
        p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);
        await db.ExecuteAsync(procedure,p,commandType:CommandType.StoredProcedure); var ok=p.Get<bool>("IsSucceeded");
        return new(p.Get<string>("Message"),(short)(ok?200:404),ReadJson(p.Get<string>("ResultJson")),ErrorCode:ok?0:404);
    }

    private static async Task<ApiResponse<JsonElement>> Mutate(string procedure, DynamicParameters p, bool returnId=true)
    {
        if(returnId) p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);
        await using var db=DBConnection.CreateConnection(); await db.ExecuteAsync(procedure,p,commandType:CommandType.StoredProcedure);
        var ok=p.Get<bool>("IsSucceeded"); var id=returnId?p.Get<long?>("ReturnId"):null;
        return new(p.Get<string>("Message"),(short)(ok?200:400),NullJson,ReturnId:id,ErrorCode:ok?0:1);
    }

    public Task<ApiResponse<JsonElement>> GetRawMaterialMovements(RawMaterialMovementListRequest r) =>
        List("dbo.USP_RAWMATERIALMOVEMENT_LIST",new DynamicParameters(new { r.MaterialId,SearchValue=r.SearchValue,r.PageSize,r.PageNo }),r);
    public Task<ApiResponse<JsonElement>> GetRawMaterialMovement(BaseIdRequest r) => Get("dbo.USP_RAWMATERIALMOVEMENT_GETBYID",new { r.Id });
    public Task<ApiResponse<JsonElement>> PostRawMaterialMovement(RawMaterialMovementInsertRequest r,long? userId) =>
        Mutate("dbo.USP_RAWMATERIALMOVEMENT_INSERT",Outputs(new { r.MaterialId,r.MovementDate,r.MovementType,r.Quantity,r.Rate,r.Reference,r.FromLocation,r.ToLocation,r.Remarks,UserId=userId }));
    public Task<ApiResponse<JsonElement>> GetRawMaterialStock(BaseListRequest r) =>
        List("dbo.USP_RAWMATERIAL_STOCK_LIST",new DynamicParameters(new { r.SearchValue,r.PageSize,r.PageNo }),r);

    public Task<ApiResponse<JsonElement>> GetPhysicalVerifications(PhysicalVerificationListRequest r) =>
        List("dbo.USP_PHYSICALVERIFICATION_LIST",new DynamicParameters(new { r.SearchValue,r.PageSize,r.PageNo }),r);
    public Task<ApiResponse<JsonElement>> GetPhysicalVerification(BaseIdRequest r) => Get("dbo.USP_PHYSICALVERIFICATION_GETBYID",new { r.Id });
    public Task<ApiResponse<JsonElement>> InsertPhysicalVerification(PhysicalVerificationInsertRequest r,long? userId) =>
        Mutate("dbo.USP_PHYSICALVERIFICATION_INSERT",Outputs(new { r.VerificationDate,r.MaterialId,r.CountedQuantity,r.Remarks,UserId=userId }));
    public Task<ApiResponse<JsonElement>> UpdatePhysicalVerification(PhysicalVerificationUpdateRequest r,long? userId) =>
        Mutate("dbo.USP_PHYSICALVERIFICATION_UPDATE",Outputs(new { r.Id,r.VerificationDate,r.MaterialId,r.CountedQuantity,r.Remarks,UserId=userId }));
    public Task<ApiResponse<JsonElement>> DeletePhysicalVerification(BaseIdRequest r,long? userId) =>
        Mutate("dbo.USP_PHYSICALVERIFICATION_DELETE",Outputs(new { r.Id,UserId=userId }),false);
    public Task<ApiResponse<JsonElement>> PostPhysicalVerification(BaseIdRequest r,long? userId) =>
        Mutate("dbo.USP_PHYSICALVERIFICATION_POST",Outputs(new { r.Id,UserId=userId }));

    public Task<ApiResponse<JsonElement>> GetFinishedGoodsMovements(FinishedGoodsMovementListRequest r) =>
        List("dbo.USP_FINISHEDGOODSMOVEMENT_LIST",new DynamicParameters(new { r.ProductId,r.SearchValue,r.PageSize,r.PageNo }),r);
    public Task<ApiResponse<JsonElement>> GetFinishedGoodsMovement(BaseIdRequest r) => Get("dbo.USP_FINISHEDGOODSMOVEMENT_GETBYID",new { r.Id });
    public Task<ApiResponse<JsonElement>> PostFinishedGoodsMovement(FinishedGoodsMovementInsertRequest r,long? userId) =>
        Mutate("dbo.USP_FINISHEDGOODSMOVEMENT_INSERT",Outputs(new { r.ProductId,r.MovementDate,r.MovementType,r.Quantity,r.Condition,r.Reference,r.Barcode,r.Remarks,UserId=userId }));
    public Task<ApiResponse<JsonElement>> GetFinishedGoodsStock(BaseListRequest r) =>
        List("dbo.USP_FINISHEDGOODS_STOCK_LIST",new DynamicParameters(new { r.SearchValue,r.PageSize,r.PageNo }),r);

    public async Task<ApiResponse<JsonElement>> FindBarcode(BarcodeLookupRequest r)
    {
        await using var db=DBConnection.CreateConnection(); var p=Outputs(new { r.Barcode });
        p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);
        await db.ExecuteAsync("dbo.USP_FINISHEDGOODS_GETBYBARCODE",p,commandType:CommandType.StoredProcedure); var ok=p.Get<bool>("IsSucceeded");
        return new(p.Get<string>("Message"),(short)(ok?200:404),ReadJson(p.Get<string>("ResultJson")),ErrorCode:ok?0:404);
    }

    public async Task<ApiResponse<JsonElement>> GetBarcodeScanLogs(BarcodeScanLogListRequest r)
    {
        await using var db=DBConnection.CreateConnection();
        var p=new DynamicParameters(new{r.SearchValue,r.PageSize,r.PageNo});
        p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);
        await db.ExecuteAsync("dbo.USP_BARCODESCANLOG_LIST",p,commandType:CommandType.StoredProcedure);
        var total=p.Get<long>("TotalRecord");
        return new(p.Get<string>("Message"),200,ReadJson(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)r.PageSize),r.PageSize,r.PageNo,total);
    }

    public async Task<ApiResponse<JsonElement>> CreateBarcodeScanLog(BarcodeScanLogInsertRequest r,long? userId)
    {
        await using var db=DBConnection.CreateConnection();
        var p=new DynamicParameters(new{r.ScanDate,r.ProductId,r.Barcode,r.Action,r.Quantity,r.Reference,UserId=userId});
        p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);
        await db.ExecuteAsync("dbo.USP_BARCODESCANLOG_INSERT",p,commandType:CommandType.StoredProcedure);
        var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),NullJson,ReturnId:ok?p.Get<long?>("ReturnId"):null,ErrorCode:ok?0:1);
    }

    public async Task<ApiResponse<JsonElement>> GetBarcodeRegisters(BarcodeRegisterListRequest r)
    {
        await using var db=DBConnection.CreateConnection();
        var p=new DynamicParameters(new{r.SearchValue,r.PageSize,r.PageNo});
        p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);
        await db.ExecuteAsync("dbo.USP_BARCODEREGISTER_LIST",p,commandType:CommandType.StoredProcedure);
        var total=p.Get<long>("TotalRecord");
        return new(p.Get<string>("Message"),200,ReadJson(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)r.PageSize),r.PageSize,r.PageNo,total);
    }

    public async Task<ApiResponse<JsonElement>> CreateBarcodeRegister(BarcodeRegisterInsertRequest r,long? userId)
    {
        await using var db=DBConnection.CreateConnection();
        var p=new DynamicParameters(new{r.Kind,r.Item,r.Barcode,r.Remarks,UserId=userId});
        p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);
        await db.ExecuteAsync("dbo.USP_BARCODEREGISTER_INSERT",p,commandType:CommandType.StoredProcedure);
        var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),NullJson,ReturnId:ok?p.Get<long?>("ReturnId"):null,ErrorCode:ok?0:1);
    }
}
