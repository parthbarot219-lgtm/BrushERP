using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.MasterData;
using BrushERP.DataRepository.Repository.MasterData;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api/MasterData/{entity}")]
[ApiController]
[Authorize]
[ModulePermission("master-data")]
public sealed class MasterDataController(IMasterDataRepository repository) : ControllerBase
{
    private long? UserId => long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;

    [HttpPost("GetAll")]
    public async Task<IActionResult> GetAll(string entity, [FromBody] MasterDataListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetAll(entity, request));

    [HttpPost("GetById")]
    public async Task<IActionResult> GetById(string entity, [FromBody] BaseIdRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetById(entity, request));

    [HttpPost("Insert")]
    public async Task<IActionResult> Insert(string entity, [FromBody] MasterWriteRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.Insert(entity, request, UserId));

    [HttpPut("Update")]
    public async Task<IActionResult> Update(string entity, [FromBody] MasterWriteRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.Update(entity, request, UserId));

    [HttpDelete("Delete")]
    public async Task<IActionResult> Delete(string entity, [FromBody] BaseIdRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.Delete(entity, request, UserId));
}
