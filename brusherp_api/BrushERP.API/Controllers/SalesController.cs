using System.Security.Claims;
using BrushERP.API.Helpers;
using BrushERP.DataAccess.Model.Sales;
using BrushERP.DataRepository.Repository.Sales;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using BrushERP.API.Security;

namespace BrushERP.API.Controllers;

[Route("api/Sales")]
[ApiController]
[Authorize]
[ModulePermission("sales")]
public sealed class SalesController(ISalesRepository repository):ControllerBase
{
 private long? UserId=>long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier),out var id)?id:null;
 [HttpPost("quotations/list")] public async Task<IActionResult> Quotations([FromBody]SalesQuotationListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetQuotations(r));
 [HttpPost("quotations")] public async Task<IActionResult> CreateQuotation([FromBody]SalesQuotationInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateQuotation(r,UserId));
 [HttpPut("quotations/status")] public async Task<IActionResult> QuotationStatus([FromBody]SalesQuotationStatusRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ChangeQuotationStatus(r,UserId));
 [HttpPost("orders/list")] public async Task<IActionResult> Orders([FromBody]SalesOrderListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetOrders(r));
 [HttpPost("orders")] public async Task<IActionResult> CreateOrder([FromBody]SalesOrderInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateOrder(r,UserId));
 [HttpPost("orders/from-quotation")] public async Task<IActionResult> ConvertQuotation([FromBody]SalesOrderFromQuoteRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ConvertQuotation(r,UserId));
 [HttpPut("orders/status")] public async Task<IActionResult> OrderStatus([FromBody]SalesOrderStatusRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ChangeOrderStatus(r,UserId));
 [HttpPost("invoices/list")] public async Task<IActionResult> Invoices([FromBody]SalesInvoiceListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetInvoices(r));
 [HttpPost("invoices")] public async Task<IActionResult> CreateInvoice([FromBody]SalesInvoiceInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateInvoice(r,UserId));
 [HttpPost("receipts/list")] public async Task<IActionResult> Receipts([FromBody]SalesReceiptListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetReceipts(r));
 [HttpPost("receipts")] public async Task<IActionResult> CreateReceipt([FromBody]SalesReceiptInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateReceipt(r,UserId));
 [HttpPost("delivery-challans/list")] public async Task<IActionResult> DeliveryChallans([FromBody]DeliveryChallanListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetDeliveryChallans(r));
 [HttpPost("delivery-challans")] public async Task<IActionResult> CreateDeliveryChallan([FromBody]DeliveryChallanInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateDeliveryChallan(r,UserId));
 [HttpPost("returns/list")] public async Task<IActionResult> SalesReturns([FromBody]SalesReturnListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetSalesReturns(r));
 [HttpPost("returns")] public async Task<IActionResult> CreateSalesReturn([FromBody]SalesReturnInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateSalesReturn(r,UserId));
 [HttpPost("dealer-prices/list")] public async Task<IActionResult> DealerPrices([FromBody]DealerPriceListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetDealerPrices(r));
 [HttpPost("dealer-prices")] public async Task<IActionResult> CreateDealerPrice([FromBody]DealerPriceInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreateDealerPrice(r,UserId));
 [HttpPut("dealer-prices")] public async Task<IActionResult> UpdateDealerPrice([FromBody]DealerPriceUpdateRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.UpdateDealerPrice(r,UserId));
 [HttpPost("payment-follow-ups/list")] public async Task<IActionResult> PaymentFollowUps([FromBody]PaymentFollowUpListRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.GetPaymentFollowUps(r));
 [HttpPost("payment-follow-ups")] public async Task<IActionResult> CreatePaymentFollowUp([FromBody]PaymentFollowUpInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreatePaymentFollowUp(r,UserId));
 [HttpPut("payment-follow-ups")] public async Task<IActionResult> UpdatePaymentFollowUp([FromBody]PaymentFollowUpUpdateRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.UpdatePaymentFollowUp(r,UserId));
 [HttpPost("pos")] public async Task<IActionResult> CreatePosSale([FromBody]PosSaleInsertRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.CreatePosSale(r,UserId));
 [HttpPost("price/resolve")] public async Task<IActionResult> ResolveSalesPrice([FromBody]SalesPriceResolveRequest r)=>ApiResponseHelper.HandleApiResponse(await repository.ResolveSalesPrice(r));
}
