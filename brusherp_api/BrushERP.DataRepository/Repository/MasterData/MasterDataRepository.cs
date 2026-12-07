using System.Data;
using System.Text.Json;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.MasterData;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.MasterData;

public sealed class MasterDataRepository : IMasterDataRepository
{
    private static readonly JsonElement NullJson = ReadJson("null");
    private static ApiResponse<JsonElement> Failure(string message, short status = 400) =>
        new(message, status, NullJson, ErrorCode: status);

    private static JsonElement ReadJson(string? value)
    {
        if (string.IsNullOrWhiteSpace(value)) return JsonDocument.Parse("null").RootElement.Clone();
        using var document = JsonDocument.Parse(value);
        return document.RootElement.Clone();
    }

    public async Task<ApiResponse<JsonElement>> GetAll(string entity, MasterDataListRequest request)
    {
        if (!MasterEntityRegistry.TryResolve(entity, out var definition)) return Failure("Unknown master module.", 404);
        await using var db = DBConnection.CreateConnection();
        var p = new DynamicParameters();
        p.Add("SearchValue", request.SearchValue);
        p.Add("SortColumn", request.SortColumn);
        p.Add("SortDirection", request.SortDirection);
        p.Add("PageSize", request.PageSize);
        p.Add("PageNo", request.PageNo);
        p.Add("ResultJson", dbType: DbType.String, size: -1, direction: ParameterDirection.Output);
        p.Add("TotalRecord", dbType: DbType.Int64, direction: ParameterDirection.Output);
        AddStatusOutputs(p);
        await db.ExecuteAsync($"dbo.USP_{definition.ProcedurePrefix}_LIST", p, commandType: CommandType.StoredProcedure);
        var total = p.Get<long>("TotalRecord");
        return new(p.Get<string>("Message"), 200, ReadJson(p.Get<string>("ResultJson")), (int)Math.Ceiling(total / (double)request.PageSize), request.PageSize, request.PageNo, total);
    }

    public async Task<ApiResponse<JsonElement>> GetById(string entity, BaseIdRequest request)
    {
        if (!MasterEntityRegistry.TryResolve(entity, out var definition)) return Failure("Unknown master module.", 404);
        await using var db = DBConnection.CreateConnection();
        var p = new DynamicParameters(new { request.Id });
        p.Add("ResultJson", dbType: DbType.String, size: -1, direction: ParameterDirection.Output);
        AddStatusOutputs(p);
        await db.ExecuteAsync($"dbo.USP_{definition.ProcedurePrefix}_GETBYID", p, commandType: CommandType.StoredProcedure);
        var ok = p.Get<bool>("IsSucceeded");
        return new(p.Get<string>("Message"), (short)(ok ? 200 : 404), ReadJson(p.Get<string>("ResultJson")), ErrorCode: ok ? 0 : 404);
    }

    public Task<ApiResponse<JsonElement>> Insert(string entity, MasterWriteRequest request, long? userId) => Mutate(entity, request, userId, false);
    public Task<ApiResponse<JsonElement>> Update(string entity, MasterWriteRequest request, long? userId) => Mutate(entity, request, userId, true);

    public async Task<ApiResponse<JsonElement>> Delete(string entity, BaseIdRequest request, long? userId)
    {
        if (!MasterEntityRegistry.TryResolve(entity, out var definition)) return Failure("Unknown master module.", 404);
        await using var db = DBConnection.CreateConnection();
        var p = new DynamicParameters(new { request.Id, DeletedBy = userId });
        AddStatusOutputs(p);
        await db.ExecuteAsync($"dbo.USP_{definition.ProcedurePrefix}_DELETE", p, commandType: CommandType.StoredProcedure);
        var ok = p.Get<bool>("IsSucceeded");
        return new(p.Get<string>("Message"), (short)(ok ? 200 : 400), NullJson, ReturnId: request.Id, ErrorCode: ok ? 0 : 1);
    }

    private static async Task<ApiResponse<JsonElement>> Mutate(string entity, MasterWriteRequest request, long? userId, bool update)
    {
        if (!MasterEntityRegistry.TryResolve(entity, out var definition)) return Failure("Unknown master module.", 404);
        if (request.Data.ValueKind != JsonValueKind.Object) return Failure("Data must be a JSON object.");
        if (update && request.Id is null or <= 0) return Failure("A valid record id is required.");
        await using var db = DBConnection.CreateConnection();
        var p = new DynamicParameters(new
        {
            Id = request.Id,
            PayloadJson = request.Data.GetRawText(),
            ActorId = userId
        });
        p.Add("ReturnId", dbType: DbType.Int64, direction: ParameterDirection.Output);
        AddStatusOutputs(p);
        await db.ExecuteAsync($"dbo.USP_{definition.ProcedurePrefix}_{(update ? "UPDATE" : "INSERT")}", p, commandType: CommandType.StoredProcedure);
        var ok = p.Get<bool>("IsSucceeded");
        var id = p.Get<long?>("ReturnId");
        return new(p.Get<string>("Message"), (short)(ok ? 200 : 400), NullJson, ReturnId: id, ErrorCode: ok ? 0 : 1);
    }

    private static void AddStatusOutputs(DynamicParameters p)
    {
        p.Add("Message", dbType: DbType.String, size: 4000, direction: ParameterDirection.Output);
        p.Add("IsSucceeded", dbType: DbType.Boolean, direction: ParameterDirection.Output);
    }
}
