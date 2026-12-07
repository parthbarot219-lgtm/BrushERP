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
  var roles=await db.QueryAsync<dynamic>("SELECT Id AS id,Name AS name,IsAdmin AS isAdmin,IsActive AS isActive FROM dbo.RoleDefinition WHERE IsDeleted=0 ORDER BY CASE WHEN IsAdmin=1 THEN 0 ELSE 1 END,Name");
  return new("Roles loaded.",200,Json(JsonSerializer.Serialize(roles)));
 }

 public async Task<ApiResponse<JsonElement>> CreateRole(RoleCreateRequest r,long? userId)
 {
  await using var db=DBConnection.CreateConnection();
  var name=r.Name.Trim();
  if(name.Length==0||name.Equals("Admin",StringComparison.OrdinalIgnoreCase)||name.Equals("Owner",StringComparison.OrdinalIgnoreCase))
   return new("Admin and Owner are protected roles.",400,NullJson,ErrorCode:1);
  var existing=await db.ExecuteScalarAsync<long?>("SELECT Id FROM dbo.RoleDefinition WHERE Name=@Name",new{Name=name});
  if(existing.HasValue)return new("A role with this name already exists.",400,NullJson,ErrorCode:1);
  var id=await db.ExecuteScalarAsync<long>("INSERT dbo.RoleDefinition(Name,IsAdmin,IsActive,CreatedBy) OUTPUT INSERTED.Id VALUES(@Name,0,1,@UserId)",new{Name=name,UserId=userId});
  await db.ExecuteAsync("INSERT dbo.RoleModulePermission(RoleId,ModuleKey,CanView,CanAdd,CanEdit,CanDelete,CanPrint,CanExport) SELECT @RoleId,ModuleKey,0,0,0,0,0,0 FROM (VALUES (N'dashboard'),(N'company'),(N'raw-material-master'),(N'finished-product-master'),(N'suppliers'),(N'dealers-customers'),(N'workers'),(N'chart-of-accounts'),(N'raw-material-stock'),(N'physical-verification'),(N'finished-goods'),(N'barcodes'),(N'barcode-management'),(N'purchase-requisition'),(N'purchase'),(N'grn'),(N'purchase-invoice'),(N'purchase-return'),(N'supplier-payment'),(N'bom'),(N'production'),(N'job-cards'),(N'material-issue'),(N'production-entry'),(N'quality-control'),(N'quality-checkpoint'),(N'rework'),(N'packaging-configuration'),(N'packaging-bom'),(N'packing-entry'),(N'attendance'),(N'worker-payments'),(N'sales-quotation'),(N'sales-order'),(N'sales-invoice'),(N'pos'),(N'dispatch'),(N'delivery-challan'),(N'receipt'),(N'sales-return'),(N'dealer-price-list'),(N'payment-follow-up'),(N'dealer-portal'),(N'vouchers'),(N'ledger'),(N'trial-balance'),(N'cash-book'),(N'bank-book'),(N'financial-statements'),(N'gst'),(N'gst-maintenance'),(N'expenses'),(N'reports'),(N'users-roles'),(N'notifications'),(N'backup-audit')) m(ModuleKey)",new{RoleId=id});
  return new("Role created.",200,Json("null"),ReturnId:id);
 }

 public async Task<ApiResponse<JsonElement>> UpdateRole(RoleUpdateRequest r,long? userId)
 {
  await using var db=DBConnection.CreateConnection();
  var role=await db.QuerySingleOrDefaultAsync<dynamic>("SELECT Id,Name,IsAdmin FROM dbo.RoleDefinition WHERE Id=@Id AND IsDeleted=0",new{r.Id});
  if(role==null)return new("Role not found.",404,NullJson,ErrorCode:404);
  if((bool)role.IsAdmin)return new("Admin role cannot be renamed or deactivated.",400,NullJson,ErrorCode:1);
  var name=r.Name.Trim();
  if(name.Length==0)return new("Role name is required.",400,NullJson,ErrorCode:1);
  var duplicate=await db.ExecuteScalarAsync<long?>("SELECT Id FROM dbo.RoleDefinition WHERE Name=@Name AND Id<>@Id",new{Name=name,Id=r.Id});
  if(duplicate.HasValue)return new("A role with this name already exists.",400,NullJson,ErrorCode:1);
  await db.ExecuteAsync("UPDATE dbo.RoleDefinition SET Name=@Name,IsActive=@IsActive,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id",new{Name=name,IsActive=r.IsActive,UserId=userId,Id=r.Id});
  await db.ExecuteAsync("UPDATE dbo.AppUser SET Role=@Name,Status=CASE WHEN @IsActive=1 THEN Status ELSE N'Inactive' END,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Role=@OldName AND IsDeleted=0",new{Name=name,OldName=(string)role.Name,IsActive=r.IsActive,UserId=userId});
  return new("Role updated.",200,NullJson);
 }

 public async Task<ApiResponse<JsonElement>> GetRolePermissions(long roleId)
 {
  await using var db=DBConnection.CreateConnection();
  var role=await db.QuerySingleOrDefaultAsync<dynamic>("SELECT Id AS roleId,Name AS roleName,IsAdmin AS isAdmin FROM dbo.RoleDefinition WHERE Id=@Id AND IsDeleted=0",new{Id=roleId});
  if(role==null)return new("Role not found.",404,NullJson,ErrorCode:404);
  var rows=await db.QueryAsync<dynamic>("SELECT @RoleId AS roleId,Name AS roleName,IsAdmin AS isAdmin,p.ModuleKey AS moduleKey,p.CanView AS canView,p.CanAdd AS canAdd,p.CanEdit AS canEdit,p.CanDelete AS canDelete,p.CanPrint AS canPrint,p.CanExport AS canExport FROM dbo.RoleDefinition r LEFT JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Id=@RoleId ORDER BY p.ModuleKey",new{RoleId=roleId});
  return new("Role permissions loaded.",200,Json(JsonSerializer.Serialize(rows)));
 }

 public async Task<ApiResponse<JsonElement>> UpdateRolePermissions(long roleId,RolePermissionsRequest r,long? userId)
 {
  await using var db=DBConnection.CreateConnection();
  var role=await db.QuerySingleOrDefaultAsync<dynamic>("SELECT Name,IsAdmin FROM dbo.RoleDefinition WHERE Id=@Id AND IsDeleted=0",new{Id=roleId});
  if(role==null)return new("Role not found.",404,NullJson,ErrorCode:1);
  if((bool)role.IsAdmin)return new("Admin permissions cannot be restricted.",400,NullJson,ErrorCode:1);
  await db.OpenAsync();await using var tx=await db.BeginTransactionAsync();
  try
  {
   foreach(var p in r.Permissions)
   {
    var view=p.CanView;var add=view&&p.CanAdd;var edit=view&&p.CanEdit;var delete=view&&p.CanDelete;var print=view&&p.CanPrint;var export=view&&p.CanExport;
    await db.ExecuteAsync("IF EXISTS(SELECT 1 FROM dbo.RoleModulePermission WHERE RoleId=@RoleId AND ModuleKey=@ModuleKey) UPDATE dbo.RoleModulePermission SET CanView=@View,CanAdd=@Add,CanEdit=@Edit,CanDelete=@Delete,CanPrint=@Print,CanExport=@Export WHERE RoleId=@RoleId AND ModuleKey=@ModuleKey ELSE INSERT dbo.RoleModulePermission(RoleId,ModuleKey,CanView,CanAdd,CanEdit,CanDelete,CanPrint,CanExport) VALUES(@RoleId,@ModuleKey,@View,@Add,@Edit,@Delete,@Print,@Export)",new{RoleId=roleId,ModuleKey=p.ModuleKey,View=view,Add=add,Edit=edit,Delete=delete,Print=print,Export=export},tx);
   }
   await tx.CommitAsync();
   return new("Role permissions saved.",200,NullJson);
  }
  catch(Exception ex){await tx.RollbackAsync();return new(ex.Message,400,NullJson,ErrorCode:1);}
 }

 public async Task<ApiResponse<JsonElement>> GetMyPermissions(long? userId,string? roleName)
 {
  await using var db=DBConnection.CreateConnection();
  var roleClaim=roleName?.Trim()??"";
  var isAdmin=roleClaim.Equals("Owner",StringComparison.OrdinalIgnoreCase)||roleClaim.Equals("Admin",StringComparison.OrdinalIgnoreCase);
  if(!isAdmin)
  {
   isAdmin=await db.ExecuteScalarAsync<bool?>("SELECT IsAdmin FROM dbo.RoleDefinition WHERE Name=@Name AND IsActive=1 AND IsDeleted=0",new{Name=roleClaim})??false;
  }
  IEnumerable<dynamic> rows;
  if(isAdmin)
  {
   rows=await db.QueryAsync<dynamic>("SELECT ModuleKey AS moduleKey,1 AS canView,1 AS canAdd,1 AS canEdit,1 AS canDelete,1 AS canPrint,1 AS canExport FROM (VALUES(N'dashboard'),(N'company'),(N'raw-material-master'),(N'finished-product-master'),(N'suppliers'),(N'dealers-customers'),(N'workers'),(N'chart-of-accounts'),(N'raw-material-stock'),(N'physical-verification'),(N'finished-goods'),(N'barcodes'),(N'barcode-management'),(N'purchase-requisition'),(N'purchase'),(N'grn'),(N'purchase-invoice'),(N'purchase-return'),(N'supplier-payment'),(N'bom'),(N'production'),(N'job-cards'),(N'material-issue'),(N'production-entry'),(N'quality-control'),(N'quality-checkpoint'),(N'rework'),(N'packaging-configuration'),(N'packaging-bom'),(N'packing-entry'),(N'attendance'),(N'worker-payments'),(N'sales-quotation'),(N'sales-order'),(N'sales-invoice'),(N'pos'),(N'dispatch'),(N'delivery-challan'),(N'receipt'),(N'sales-return'),(N'dealer-price-list'),(N'payment-follow-up'),(N'dealer-portal'),(N'vouchers'),(N'ledger'),(N'trial-balance'),(N'cash-book'),(N'bank-book'),(N'financial-statements'),(N'gst'),(N'gst-maintenance'),(N'expenses'),(N'reports'),(N'users-roles'),(N'notifications'),(N'backup-audit')) m(ModuleKey)");
  }
  else
  {
   rows=await db.QueryAsync<dynamic>("SELECT p.ModuleKey AS moduleKey,p.CanView AS canView,p.CanAdd AS canAdd,p.CanEdit AS canEdit,p.CanDelete AS canDelete,p.CanPrint AS canPrint,p.CanExport AS canExport FROM dbo.RoleDefinition r JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Name=@RoleName AND r.IsActive=1 AND r.IsDeleted=0",new{RoleName=roleClaim});
  }
  var result=new{isAdmin,permissions=rows};
  return new("Permissions loaded.",200,Json(JsonSerializer.Serialize(result)));
 }
  public async Task<ApiResponse<JsonElement>> GetPresets()
  {
   await using var db=DBConnection.CreateConnection();
   var rows=await db.QueryAsync<dynamic>("SELECT PresetName AS presetName,ModuleKey AS moduleKey,CanView AS canView,CanAdd AS canAdd,CanEdit AS canEdit,CanDelete AS canDelete,CanPrint AS canPrint,CanExport AS canExport FROM dbo.RolePreset ORDER BY PresetName,ModuleKey");
   return new("Role presets loaded.",200,Json(JsonSerializer.Serialize(rows)));
  }
}
