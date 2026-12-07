using System.Text.Json;
using BrushERP.DataAccess.Model.Common;

namespace BrushERP.DataRepository.Repository.RolePermission;

public interface IRolePermissionRepository
{
 Task<ApiResponse<JsonElement>> GetRoles(long? userId);
 Task<ApiResponse<JsonElement>> CreateRole(RoleCreateRequest request,long? userId);
 Task<ApiResponse<JsonElement>> UpdateRole(RoleUpdateRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetRolePermissions(long roleId);
 Task<ApiResponse<JsonElement>> UpdateRolePermissions(long roleId,RolePermissionsRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetMyPermissions(long? userId,string? roleName);
 Task<ApiResponse<JsonElement>> GetPresets();
}
