using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.RawMaterial;
using BrushERP.DataRepository.Repository.RawMaterial;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api/RawMaterial")]
[ApiController]
[Authorize]
[ModulePermission("raw-material-master")]
public sealed class RawMaterialController(IRawMaterialRepository repository) : ControllerBase
{
    private long? UserId => long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;

    [HttpPost("GetAllRawMaterial")]
    public async Task<IActionResult> GetAll([FromBody] RawMaterialListRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetAll(request));

    [HttpGet("GetSuppliers")]
    public async Task<IActionResult> GetSuppliers() =>
        ApiResponseHelper.HandleApiResponse(await repository.GetSuppliers());

    [HttpPost("GetRawMaterialById")]
    public async Task<IActionResult> GetById([FromBody] BaseIdRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.GetById(request));

    [HttpPost("InsertRawMaterial")]
    public async Task<IActionResult> Insert([FromBody] RawMaterialInsertRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.Insert(request, UserId));

    [HttpPut("UpdateRawMaterial")]
    public async Task<IActionResult> Update([FromBody] RawMaterialUpdateRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.Update(request, UserId));

    [HttpDelete("DeleteRawMaterial")]
    public async Task<IActionResult> Delete([FromBody] BaseIdRequest request) =>
        ApiResponseHelper.HandleApiResponse(await repository.Delete(request, UserId));
}
