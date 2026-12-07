using System.Data;
using System.Text.Json;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Purchasing;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.Purchasing;

public sealed class PurchasingRepository : IPurchasingRepository
{
    private static JsonElement Json(string? text){using var d=JsonDocument.Parse(string.IsNullOrWhiteSpace(text)?"null":text);return d.RootElement.Clone();}
    private static DynamicParameters Output(object? values=null,bool withId=false){var p=new DynamicParameters(values);if(withId)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);return p;}
    private static async Task<ApiResponse<JsonElement>> List(string proc,object values,int page,int size)
    {
        var p=Output(values);p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);
        await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(proc,p,commandType:CommandType.StoredProcedure);var total=p.Get<long>("TotalRecord");
        return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(total/(double)size),size,page,total);
    }
    private static async Task<ApiResponse<JsonElement>> Mutate(string proc,DynamicParameters p,bool withId=false)
    {
        if(withId)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);
        await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(proc,p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");
        return new(p.Get<string>("Message"),(short)(ok?200:400),Json("null"),ReturnId:withId?p.Get<long?>("ReturnId"):null,ErrorCode:ok?0:1);
    }
    public Task<ApiResponse<JsonElement>> GetRequisitions(PurchaseRequisitionListRequest r)=>List("dbo.USP_PURCHASEREQUISITION_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
    public Task<ApiResponse<JsonElement>> CreateRequisition(PurchaseRequisitionInsertRequest r,long? u)=>Mutate("dbo.USP_PURCHASEREQUISITION_INSERT",Output(new{r.RequisitionDate,r.MaterialId,r.Quantity,r.RequiredBy,r.RequestedBy,r.Remarks,UserId=u}),true);
    public Task<ApiResponse<JsonElement>> ChangeRequisitionStatus(PurchaseRequisitionStatusRequest r,long? u)=>Mutate("dbo.USP_PURCHASEREQUISITION_STATUS",Output(new{r.Id,r.Status,UserId=u}));
    public Task<ApiResponse<JsonElement>> ConvertRequisition(PurchaseRequisitionConvertRequest r,long? u)=>Mutate("dbo.USP_PURCHASEREQUISITION_CONVERT",Output(new{r.Id,r.SupplierId,r.Rate,r.ExpectedDate,UserId=u}),true);
    public Task<ApiResponse<JsonElement>> GetOrders(PurchaseOrderListRequest r)=>List("dbo.USP_PURCHASEORDER_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
    public Task<ApiResponse<JsonElement>> CreateOrder(PurchaseOrderInsertRequest r,long? u)=>Mutate("dbo.USP_PURCHASEORDER_INSERT",Output(new{r.OrderDate,r.SupplierId,r.MaterialId,r.Quantity,r.Rate,r.ExpectedDate,r.Remarks,UserId=u}),true);
    public Task<ApiResponse<JsonElement>> ChangeOrderStatus(PurchaseOrderStatusRequest r,long? u)=>Mutate("dbo.USP_PURCHASEORDER_STATUS",Output(new{r.Id,r.Status,UserId=u}));
    public Task<ApiResponse<JsonElement>> GetGRNs(PurchaseGRNListRequest r)=>List("dbo.USP_PURCHASEGRN_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
    public Task<ApiResponse<JsonElement>> CreateGRN(PurchaseGRNInsertRequest r,long? u)=>Mutate("dbo.USP_PURCHASEGRN_INSERT",Output(new{r.ReceiptDate,r.PurchaseOrderId,r.ReceivedQuantity,r.AcceptedQuantity,r.ChallanNumber,r.Remarks,UserId=u}),true);
    public Task<ApiResponse<JsonElement>> GetInvoices(PurchaseInvoiceListRequest r)=>List("dbo.USP_PURCHASEINVOICE_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
    public Task<ApiResponse<JsonElement>> CreateInvoice(PurchaseInvoiceInsertRequest r,long? u)=>Mutate("dbo.USP_PURCHASEINVOICE_INSERT",Output(new{r.PurchaseOrderId,r.InvoiceNumber,r.InvoiceDate,r.BilledQuantity,r.Rate,r.GstPercent,r.InventoryAccountId,r.InputTaxAccountId,r.PayableAccountId,r.DueDate,UserId=u}),true);
    public Task<ApiResponse<JsonElement>> GetSupplierPayments(SupplierPaymentListRequest r)=>List("dbo.USP_SUPPLIERPAYMENT_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
    public Task<ApiResponse<JsonElement>> CreateSupplierPayment(SupplierPaymentInsertRequest r,long? u)=>Mutate("dbo.USP_SUPPLIERPAYMENT_INSERT",Output(new{r.PaymentDate,r.SupplierId,r.PurchaseInvoiceId,r.Mode,r.Amount,r.PaymentAccountId,r.PayableAccountId,r.Reference,r.Remarks,UserId=u}),true);
    public Task<ApiResponse<JsonElement>> GetReturns(PurchaseReturnListRequest r)=>List("dbo.USP_PURCHASERETURN_LIST",new{r.SearchValue,r.PageSize,r.PageNo},r.PageNo,r.PageSize);
    public Task<ApiResponse<JsonElement>> CreateReturn(PurchaseReturnInsertRequest r,long? u)=>Mutate("dbo.USP_PURCHASERETURN_INSERT",Output(new{r.ReturnDate,r.PurchaseOrderId,r.PurchaseInvoiceId,r.Quantity,r.Reason,r.Remarks,UserId=u}),true);
}
