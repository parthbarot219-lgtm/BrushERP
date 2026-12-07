using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Purchasing;
using BrushERP.DataRepository.Repository.Purchasing;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api/Purchasing")]
[ApiController]
[Authorize]
[ModulePermission("purchase")]
public sealed class PurchasingController(IPurchasingRepository repository) : ControllerBase
{
    private long? UserId=>long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier),out var id)?id:null;
    [HttpPost("requisitions/list")] public async Task<IActionResult> Requisitions([FromBody]PurchaseRequisitionListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetRequisitions(r));
    [HttpPost("requisitions")] public async Task<IActionResult> CreateRequisition([FromBody]PurchaseRequisitionInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateRequisition(r,UserId));
    [HttpPut("requisitions/status")] public async Task<IActionResult> RequisitionStatus([FromBody]PurchaseRequisitionStatusRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ChangeRequisitionStatus(r,UserId));
    [HttpPost("requisitions/convert")] public async Task<IActionResult> ConvertRequisition([FromBody]PurchaseRequisitionConvertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ConvertRequisition(r,UserId));
    [HttpPost("orders/list")] public async Task<IActionResult> Orders([FromBody]PurchaseOrderListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetOrders(r));
    [HttpPost("orders")] public async Task<IActionResult> CreateOrder([FromBody]PurchaseOrderInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateOrder(r,UserId));
    [HttpPut("orders/status")] public async Task<IActionResult> OrderStatus([FromBody]PurchaseOrderStatusRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ChangeOrderStatus(r,UserId));
    [HttpPost("grn/list")] public async Task<IActionResult> GRNs([FromBody]PurchaseGRNListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetGRNs(r));
    [HttpPost("grn")] public async Task<IActionResult> CreateGRN([FromBody]PurchaseGRNInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateGRN(r,UserId));
    [HttpPost("invoices/list")] public async Task<IActionResult> Invoices([FromBody]PurchaseInvoiceListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetInvoices(r));
    [HttpPost("invoices")] public async Task<IActionResult> CreateInvoice([FromBody]PurchaseInvoiceInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateInvoice(r,UserId));
    [HttpPost("supplier-payments/list")] public async Task<IActionResult> SupplierPayments([FromBody]SupplierPaymentListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetSupplierPayments(r));
    [HttpPost("supplier-payments")] public async Task<IActionResult> CreateSupplierPayment([FromBody]SupplierPaymentInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateSupplierPayment(r,UserId));
    [HttpPost("returns/list")] public async Task<IActionResult> Returns([FromBody]PurchaseReturnListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetReturns(r));
    [HttpPost("returns")] public async Task<IActionResult> CreateReturn([FromBody]PurchaseReturnInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateReturn(r,UserId));
}
