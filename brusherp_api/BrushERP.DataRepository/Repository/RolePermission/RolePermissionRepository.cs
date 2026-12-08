using System.Data;
using System.Text.Json;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.RolePermission;

public sealed class RolePermissionRepository:IRolePermissionRepository
{
 private static JsonElement Json(string value){using var d=JsonDocument.Parse(string.IsNullOrWhiteSpace(value)?"null":value);return d.RootElement.Clone();}
 private static readonly JsonElement NullJson=Json("null");

 public async Task<ApiResponse<JsonElement>> GetRoles(long? userId)
 {
  await using var db=DBConnection.CreateConnection();
  var p=new DynamicParameters();p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_ROLE_LIST",p,commandType:CommandType.StoredProcedure);
  var roles=Json(p.Get<string>("ResultJson")??"[]");
  return new("Roles loaded.",200,Json(JsonSerializer.Serialize(roles)));
 }

 public async Task<ApiResponse<JsonElement>> CreateRole(RoleCreateRequest r,long? userId)
 {
  await using var db=DBConnection.CreateConnection();
  var name=r.Name.Trim();
  if(name.Length==0||name.Equals("Admin",StringComparison.OrdinalIgnoreCase)||name.Equals("Owner",StringComparison.OrdinalIgnoreCase))
   return new("Admin and Owner are protected roles.",400,NullJson,ErrorCode:1);
  var p=new DynamicParameters(new{Name=name,UserId=userId});p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_ROLE_CREATE",p,commandType:CommandType.StoredProcedure);
  var ok=p.Get<bool>("IsSucceeded");if(!ok)return new(p.Get<string>("Message"),400,NullJson,ErrorCode:1);var id=p.Get<long>("ReturnId");
  return new("Role created.",200,Json("null"),ReturnId:id);
 }

 public async Task<ApiResponse<JsonElement>> UpdateRole(RoleUpdateRequest r,long? userId)
 {
  await using var db=DBConnection.CreateConnection();
  var name=r.Name.Trim();var p=new DynamicParameters(new{r.Id,Name=name,r.IsActive,UserId=userId});p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_ROLE_UPDATE",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");if(!ok){var message=p.Get<string>("Message");var status=message=="Role not found."?404:400;return new(message,(short)status,NullJson,ErrorCode:status);} 
  return new("Role updated.",200,NullJson);
 }

 public async Task<ApiResponse<JsonElement>> GetRolePermissions(long roleId)
 {
  await using var db=DBConnection.CreateConnection();
  var p=new DynamicParameters(new{RoleId=roleId});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_ROLE_PERMISSION_GET",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");if(!ok)return new(p.Get<string>("Message"),404,NullJson,ErrorCode:404);var rows=Json(p.Get<string>("ResultJson")??"[]");
  return new("Role permissions loaded.",200,Json(JsonSerializer.Serialize(rows)));
 }

 public async Task<ApiResponse<JsonElement>> UpdateRolePermissions(long roleId,RolePermissionsRequest r,long? userId)
 {
  await using var db=DBConnection.CreateConnection();
  var p=new DynamicParameters(new{RoleId=roleId,PermissionsJson=JsonSerializer.Serialize(r.Permissions),UserId=userId});p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_ROLE_PERMISSION_UPDATE",p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");if(!ok)
  {
   var message=p.Get<string>("Message");var status=message=="Role not found."?404:400;return new(message,(short)status,NullJson,ErrorCode:status);
  }
    return new(p.Get<string>("Message"),200,NullJson);
   }

 public async Task<ApiResponse<JsonElement>> GetMyPermissions(long? userId,string? roleName)
 {
  await using var db=DBConnection.CreateConnection();
  var p=new DynamicParameters(new{RoleName=roleName?.Trim()??""});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_ROLE_MY_PERMISSIONS",p,commandType:CommandType.StoredProcedure);
  return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")??"{}"));
 }
  public async Task<ApiResponse<JsonElement>> GetPresets()
  {
   await using var db=DBConnection.CreateConnection();
   var p=new DynamicParameters();p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);await db.ExecuteAsync("dbo.USP_ROLE_PRESET_LIST",p,commandType:CommandType.StoredProcedure);
   var rows=Json(p.Get<string>("ResultJson")??"[]");
   return new("Role presets loaded.",200,Json(JsonSerializer.Serialize(rows)));
  }
}
