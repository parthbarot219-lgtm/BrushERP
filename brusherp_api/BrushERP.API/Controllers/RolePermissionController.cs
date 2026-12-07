using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataRepository.Repository.RolePermission;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api")]
[ApiController]
[Authorize]
[ModulePermission("users-roles")]
public sealed class RolePermissionController(IRolePermissionRepository repository):ControllerBase
{
 private long? UserId=>long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier),out var id)?id:null;
 private bool IsAdmin=>User.IsInRole("Admin")||User.IsInRole("Owner");

 [HttpGet("roles")]
 public async Task<IActionResult> GetRoles()=>ApiResponseHelper.HandleApiResponse(await repository.GetRoles(UserId));

 [HttpPost("roles")]
 public async Task<IActionResult> CreateRole([FromBody]RoleCreateRequest r)
 {if(!IsAdmin)return Forbid();return ApiResponseHelper.HandleApiResponse(await repository.CreateRole(r,UserId));}

 [HttpPut("roles")]
 public async Task<IActionResult> UpdateRole([FromBody]RoleUpdateRequest r)
 {if(!IsAdmin)return Forbid();return ApiResponseHelper.HandleApiResponse(await repository.UpdateRole(r,UserId));}

 [HttpGet("roles/presets")]
 public async Task<IActionResult> GetPresets()=>ApiResponseHelper.HandleApiResponse(await repository.GetPresets());

 [HttpGet("roles/{id:long}/permissions")]
 public async Task<IActionResult> GetRolePermissions(long id)=>ApiResponseHelper.HandleApiResponse(await repository.GetRolePermissions(id));

 [HttpPut("roles/{id:long}/permissions")]
 public async Task<IActionResult> UpdateRolePermissions(long id,[FromBody]RolePermissionsRequest r)
 {if(!IsAdmin)return Forbid();return ApiResponseHelper.HandleApiResponse(await repository.UpdateRolePermissions(id,r,UserId));}

 [HttpGet("auth/my-permissions")]
 public async Task<IActionResult> MyPermissions()
 {
  var role=User.FindFirstValue(ClaimTypes.Role);
  return ApiResponseHelper.HandleApiResponse(await repository.GetMyPermissions(UserId,role));
 }
}
