using System.Text.Json;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Sales;

namespace BrushERP.DataRepository.Repository.Sales;

public interface ISalesRepository
{
 Task<ApiResponse<JsonElement>> GetQuotations(SalesQuotationListRequest request);
 Task<ApiResponse<JsonElement>> CreateQuotation(SalesQuotationInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> ChangeQuotationStatus(SalesQuotationStatusRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetOrders(SalesOrderListRequest request);
 Task<ApiResponse<JsonElement>> CreateOrder(SalesOrderInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> ConvertQuotation(SalesOrderFromQuoteRequest request,long? userId);
 Task<ApiResponse<JsonElement>> ChangeOrderStatus(SalesOrderStatusRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetInvoices(SalesInvoiceListRequest request);
 Task<ApiResponse<JsonElement>> CreateInvoice(SalesInvoiceInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetReceipts(SalesReceiptListRequest request);
 Task<ApiResponse<JsonElement>> CreateReceipt(SalesReceiptInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetDeliveryChallans(DeliveryChallanListRequest request);
 Task<ApiResponse<JsonElement>> CreateDeliveryChallan(DeliveryChallanInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetSalesReturns(SalesReturnListRequest request);
 Task<ApiResponse<JsonElement>> CreateSalesReturn(SalesReturnInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetDealerPrices(DealerPriceListRequest request);
 Task<ApiResponse<JsonElement>> CreateDealerPrice(DealerPriceInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> UpdateDealerPrice(DealerPriceUpdateRequest request,long? userId);
 Task<ApiResponse<JsonElement>> GetPaymentFollowUps(PaymentFollowUpListRequest request);
 Task<ApiResponse<JsonElement>> CreatePaymentFollowUp(PaymentFollowUpInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> UpdatePaymentFollowUp(PaymentFollowUpUpdateRequest request,long? userId);
 Task<ApiResponse<JsonElement>> CreatePosSale(PosSaleInsertRequest request,long? userId);
 Task<ApiResponse<JsonElement>> ResolveSalesPrice(SalesPriceResolveRequest request);
}
