using System.Text.Json;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Purchasing;

namespace BrushERP.DataRepository.Repository.Purchasing;

public interface IPurchasingRepository
{
    Task<ApiResponse<JsonElement>> GetRequisitions(PurchaseRequisitionListRequest request);
    Task<ApiResponse<JsonElement>> CreateRequisition(PurchaseRequisitionInsertRequest request,long? userId);
    Task<ApiResponse<JsonElement>> ChangeRequisitionStatus(PurchaseRequisitionStatusRequest request,long? userId);
    Task<ApiResponse<JsonElement>> ConvertRequisition(PurchaseRequisitionConvertRequest request,long? userId);
    Task<ApiResponse<JsonElement>> GetOrders(PurchaseOrderListRequest request);
    Task<ApiResponse<JsonElement>> CreateOrder(PurchaseOrderInsertRequest request,long? userId);
    Task<ApiResponse<JsonElement>> ChangeOrderStatus(PurchaseOrderStatusRequest request,long? userId);
    Task<ApiResponse<JsonElement>> GetGRNs(PurchaseGRNListRequest request);
    Task<ApiResponse<JsonElement>> CreateGRN(PurchaseGRNInsertRequest request,long? userId);
    Task<ApiResponse<JsonElement>> GetInvoices(PurchaseInvoiceListRequest request);
    Task<ApiResponse<JsonElement>> CreateInvoice(PurchaseInvoiceInsertRequest request,long? userId);
    Task<ApiResponse<JsonElement>> GetSupplierPayments(SupplierPaymentListRequest request);
    Task<ApiResponse<JsonElement>> CreateSupplierPayment(SupplierPaymentInsertRequest request,long? userId);
    Task<ApiResponse<JsonElement>> GetReturns(PurchaseReturnListRequest request);
    Task<ApiResponse<JsonElement>> CreateReturn(PurchaseReturnInsertRequest request,long? userId);
}
