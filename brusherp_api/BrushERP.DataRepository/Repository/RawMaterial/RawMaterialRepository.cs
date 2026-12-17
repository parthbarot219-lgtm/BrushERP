using System.Data;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.RawMaterial;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.RawMaterial;

public sealed class RawMaterialRepository : IRawMaterialRepository
{
    public async Task<ApiResponse<IReadOnlyList<RawMaterialSupplierOption>>> GetSuppliers()
    {
        await using var db = DBConnection.CreateConnection();
        var rows = (await db.QueryAsync<RawMaterialSupplierOption>("dbo.USP_RAWMATERIAL_SUPPLIER_OPTIONS", commandType: CommandType.StoredProcedure)).AsList();
        return new("Supplier options loaded.", 200, rows);
    }

    public async Task<ApiResponse<IReadOnlyList<RawMaterialResponse>>> GetAll(RawMaterialListRequest request)
    {
        await using var db = DBConnection.CreateConnection();
        var p = new DynamicParameters();
        p.Add("SearchValue", request.SearchValue);
        p.Add("SortColumn", request.SortColumn);
        p.Add("SortDirection", request.SortDirection);
        p.Add("PageSize", request.PageSize);
        p.Add("PageNo", request.PageNo);
        p.Add("TotalRecord", dbType: DbType.Int64, direction: ParameterDirection.Output);
        p.Add("Message", dbType: DbType.String, size: 4000, direction: ParameterDirection.Output);
        p.Add("IsSucceeded", dbType: DbType.Boolean, direction: ParameterDirection.Output);
        var rows = (await db.QueryAsync<RawMaterialResponse>("dbo.USP_RAWMATERIAL_LIST", p, commandType: CommandType.StoredProcedure)).AsList();
        var total = p.Get<long>("TotalRecord");
        return new(p.Get<string>("Message"), 200, rows, (int)Math.Ceiling(total / (double)request.PageSize), request.PageSize, request.PageNo, total);
    }

    public async Task<ApiResponse<RawMaterialResponse>> GetById(BaseIdRequest request)
    {
        await using var db = DBConnection.CreateConnection();
        var p = new DynamicParameters(new { request.Id });
        p.Add("Message", dbType: DbType.String, size: 4000, direction: ParameterDirection.Output);
        p.Add("IsSucceeded", dbType: DbType.Boolean, direction: ParameterDirection.Output);
        var row = await db.QuerySingleOrDefaultAsync<RawMaterialResponse>("dbo.USP_RAWMATERIAL_GETBYID", p, commandType: CommandType.StoredProcedure);
        var ok = p.Get<bool>("IsSucceeded");
        return new(p.Get<string>("Message"), (short)(ok ? 200 : 404), row, ErrorCode: ok ? 0 : 404);
    }

    public Task<ApiResponse<object>> Insert(RawMaterialInsertRequest request, long? userId) => Mutate("dbo.USP_RAWMATERIAL_INSERT", request, userId, false);

    public Task<ApiResponse<object>> Update(RawMaterialUpdateRequest request, long? userId) => Mutate("dbo.USP_RAWMATERIAL_UPDATE", request, userId, true);

    public Task<ApiResponse<object>> Delete(BaseIdRequest request, long? userId) => Mutate("dbo.USP_RAWMATERIAL_DELETE", new { request.Id, DeletedBy = userId }, userId, false, request.Id);

    private static async Task<ApiResponse<object>> Mutate(string procedure, object request, long? userId, bool update, long? id = null)
    {
        await using var db = DBConnection.CreateConnection();
        var p = new DynamicParameters(request);
        if (procedure.EndsWith("DELETE", StringComparison.Ordinal))
            p = new DynamicParameters(new { Id = id, DeletedBy = userId });
        else
            p.Add(update ? "UpdatedBy" : "CreatedBy", userId);
        if (!update && !procedure.EndsWith("DELETE", StringComparison.Ordinal))
        {
            p.Add("ReturnId", dbType: DbType.Int64, direction: ParameterDirection.Output);
        }
        p.Add("Message", dbType: DbType.String, size: 4000, direction: ParameterDirection.Output);
        p.Add("IsSucceeded", dbType: DbType.Boolean, direction: ParameterDirection.Output);
        await db.ExecuteAsync(procedure, p, commandType: CommandType.StoredProcedure);
        var ok = p.Get<bool>("IsSucceeded");
        long? returnId = !update && !procedure.EndsWith("DELETE", StringComparison.Ordinal) && ok ? p.Get<long>("ReturnId") : id;
        return new(p.Get<string>("Message"), (short)(ok ? 200 : 400), null, ReturnId: returnId, ErrorCode: ok ? 0 : 1);
    }
}
