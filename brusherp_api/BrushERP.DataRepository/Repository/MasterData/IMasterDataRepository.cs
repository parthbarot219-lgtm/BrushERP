using System.Text.Json;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.MasterData;

namespace BrushERP.DataRepository.Repository.MasterData;

public interface IMasterDataRepository
{
    Task<ApiResponse<JsonElement>> GetAll(string entity, MasterDataListRequest request);
    Task<ApiResponse<JsonElement>> GetById(string entity, BaseIdRequest request);
    Task<ApiResponse<JsonElement>> Insert(string entity, MasterWriteRequest request, long? userId);
    Task<ApiResponse<JsonElement>> Update(string entity, MasterWriteRequest request, long? userId);
    Task<ApiResponse<JsonElement>> Delete(string entity, BaseIdRequest request, long? userId);
}
