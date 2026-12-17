using System.Security.Claims;
using BrushERP.DataAccess.Utility;
using Dapper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;

namespace BrushERP.API.Security;

public sealed class ModulePermissionFilter:IAsyncAuthorizationFilter
{
 public async Task OnAuthorizationAsync(AuthorizationFilterContext context)
 {
  var endpoint=context.HttpContext.GetEndpoint();
  var descriptor=context.ActionDescriptor;
  var attribute=descriptor.EndpointMetadata.OfType<ModulePermissionAttribute>().FirstOrDefault();
  if(attribute==null)return;
  var user=context.HttpContext.User;
  if(!(user.Identity?.IsAuthenticated??false))return;
  var currentPath=context.HttpContext.Request.Path.Value?.ToLowerInvariant()??"";
  if(currentPath.Contains("/auth/my-permissions"))return;
  var role=user.FindFirstValue(ClaimTypes.Role)?.Trim()??"";
  if(role.Equals("Owner",StringComparison.OrdinalIgnoreCase)||role.Equals("Admin",StringComparison.OrdinalIgnoreCase))return;
  await using var db=DBConnection.CreateConnection();
  var roleCheck=new DynamicParameters();roleCheck.Add("Role",role);roleCheck.Add("ModuleKey","");roleCheck.Add("Permission","CanView");roleCheck.Add("Allowed",dbType:System.Data.DbType.Boolean,direction:System.Data.ParameterDirection.Output);roleCheck.Add("IsAdmin",dbType:System.Data.DbType.Boolean,direction:System.Data.ParameterDirection.Output);
  await db.ExecuteAsync("dbo.USP_MODULE_PERMISSION_CHECK",roleCheck,commandType:System.Data.CommandType.StoredProcedure);
  var isAdmin=roleCheck.Get<bool>("IsAdmin");
  if(isAdmin)return;

  var moduleKey=attribute.ModuleKey;
  var method=context.HttpContext.Request.Method;
  var path=context.HttpContext.Request.Path.Value?.ToLowerInvariant()??"";
  if(moduleKey=="master-data")
  {
   var entity=context.RouteData.Values["entity"]?.ToString();
   moduleKey=entity switch
   {
    "company-branch"=>"company",
    "raw-material"=>"raw-material-master",
    "raw-material-master"=>"raw-material-master",
    "raw-material-category"=>"raw-material-master",
    "raw-material-subcategory"=>"raw-material-master",
    "finished-product"=>"finished-product-master",
    "final-product-category"=>"finished-product-master",
    "final-product-subcategory"=>"finished-product-master",
    "supplier"=>"suppliers",
    "dealer-customer"=>"dealers-customers",
    "worker"=>"workers",
    "chart-of-account"=>"chart-of-accounts",
    "app-user"=>"users-roles",
    _=>entity??""
   };
  }
  else if(moduleKey=="inventory")
  {
   moduleKey=path.Contains("raw-material")?"raw-material-stock":
    path.Contains("physical")?"physical-verification":
    path.Contains("finished-goods")?"finished-goods":
    path.Contains("barcode")?"barcodes":"inventory";
  }
  else if(moduleKey=="purchase")
  {
   moduleKey=path.Contains("requisition")?"purchase-requisition":
    path.Contains("grn")?"grn":path.Contains("invoice")?"purchase-invoice":
    path.Contains("return")?"purchase-return":path.Contains("supplier-payment")?"supplier-payment":"purchase";
  }
  else if(moduleKey=="manufacturing")
  {
   moduleKey=path.Contains("bom")?"bom":path.Contains("production-orders")?"production":
    path.Contains("job")?"job-cards":path.Contains("material-issue")?"material-issue":
    path.Contains("production-entry")?"production-entry":path.Contains("quality-checkpoint")?"quality-checkpoint":
    path.Contains("quality")?"quality-control":path.Contains("rework")?"rework":
    path.Contains("packaging-bom")?"packaging-bom":path.Contains("packaging")?"packaging-configuration":
    path.Contains("packing")?"packing-entry":"manufacturing";
  }
  else if(moduleKey=="sales")
  {
   moduleKey=path.Contains("quotation")?"sales-quotation":path.Contains("orders")?"sales-order":
    path.Contains("invoice")?"sales-invoice":path.Contains("pos")?"pos":
    path.Contains("challan")||path.Contains("dispatch")?"dispatch":path.Contains("receipts")?"receipt":
    path.Contains("returns")?"sales-return":path.Contains("dealer-prices")?"dealer-price-list":
    path.Contains("payment-follow")?"payment-follow-up":path.Contains("dealer")?"dealer-portal":"sales";
  }
  else if(moduleKey=="accounting")
  {
   moduleKey=path.Contains("gst")?"gst":path.Contains("expense")?"expenses":
    path.Contains("workers")?"workers":path.Contains("notification")?"notifications":
    path.Contains("backup")?"backup-audit":path.Contains("trial")?"trial-balance":
    path.Contains("financial")?"financial-statements":path.Contains("party-ledger")?"ledger":
    path.Contains("voucher")?"vouchers":"accounting";
  }
  var required=method switch
  {
   "PUT"=>"CanEdit",
   "DELETE"=>"CanDelete",
   "GET"=>"CanView",
   "POST"=>path.Contains("/list")||path.Contains("/get")||path.Contains("/report")||path.Contains("/resolve")||path.Contains("/my-permissions")?"CanView":
      path.Contains("status")||path.Contains("update")||path.Contains("delete")||path.Contains("convert")||path.Contains("from-quotation")||path.Contains("approve")||path.Contains("cancel")||path.Contains("post")||path.Contains("reverse")||path.Contains("done")||path.Contains("/generate")?"CanEdit":"CanAdd",
   _=>"CanView"
  };
  var permissionParams=new DynamicParameters();
  permissionParams.Add("Role",role);permissionParams.Add("ModuleKey",moduleKey);permissionParams.Add("Permission",required);
  permissionParams.Add("Allowed",dbType:System.Data.DbType.Boolean,direction:System.Data.ParameterDirection.Output);
  permissionParams.Add("IsAdmin",dbType:System.Data.DbType.Boolean,direction:System.Data.ParameterDirection.Output);
  await db.ExecuteAsync("dbo.USP_MODULE_PERMISSION_CHECK",permissionParams,commandType:System.Data.CommandType.StoredProcedure);
  var allowed=permissionParams.Get<bool>("Allowed");
  if(!allowed)context.Result=new ObjectResult(new{message="You do not have access to this module."}){StatusCode=403};
 }
}
