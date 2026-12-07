using System.ComponentModel.DataAnnotations;
using System.Text.Json;
using BrushERP.DataAccess.Model.Base;

namespace BrushERP.DataAccess.Model.MasterData;

public sealed class MasterDataListRequest : BaseListRequest { }

public sealed class MasterWriteRequest
{
    [Range(1, long.MaxValue)] public long? Id { get; init; }
    public JsonElement Data { get; init; }
}
