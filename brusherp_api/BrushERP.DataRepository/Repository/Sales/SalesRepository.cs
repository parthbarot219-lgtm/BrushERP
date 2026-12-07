using System.Data;
using System.Text.Json;
using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.Sales;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataRepository.Repository.Sales;

public sealed class SalesRepository:ISalesRepository
{
 private static JsonElement Json(string? value){using var d=JsonDocument.Parse(string.IsNullOrWhiteSpace(value)?"null":value);return d.RootElement.Clone();}
 private static DynamicParameters Output(object? values=null,bool id=false){var p=new DynamicParameters(values);if(id)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);p.Add("Message",dbType:DbType.String,size:4000,direction:ParameterDirection.Output);p.Add("IsSucceeded",dbType:DbType.Boolean,direction:ParameterDirection.Output);return p;}
 private static async Task<ApiResponse<JsonElement>> List(string proc,BaseListRequest r){var p=Output(new{r.SearchValue,r.PageSize,r.PageNo});p.Add("ResultJson",dbType:DbType.String,size:-1,direction:ParameterDirection.Output);p.Add("TotalRecord",dbType:DbType.Int64,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(proc,p,commandType:CommandType.StoredProcedure);var n=p.Get<long>("TotalRecord");return new(p.Get<string>("Message"),200,Json(p.Get<string>("ResultJson")),(int)Math.Ceiling(n/(double)r.PageSize),r.PageSize,r.PageNo,n);}
 private static async Task<ApiResponse<JsonElement>> Mutate(string proc,DynamicParameters p,bool id=true){if(id)p.Add("ReturnId",dbType:DbType.Int64,direction:ParameterDirection.Output);await using var db=DBConnection.CreateConnection();await db.ExecuteAsync(proc,p,commandType:CommandType.StoredProcedure);var ok=p.Get<bool>("IsSucceeded");return new(p.Get<string>("Message"),(short)(ok?200:400),Json("null"),ReturnId:id?p.Get<long?>("ReturnId"):null,ErrorCode:ok?0:1);}
 private async Task<decimal> ResolveRate(long customerId,long productId,DateTime priceDate,decimal supplied)
 {
  if(supplied>0)return supplied;
  await using var db=DBConnection.CreateConnection();
  var resolved=await db.ExecuteScalarAsync<decimal?>("SELECT COALESCE((SELECT TOP 1 d.Rate FROM dbo.DealerPriceList d WHERE d.CustomerId=@CustomerId AND d.ProductId=@ProductId AND d.Status=N'Active' AND d.IsDeleted=0 AND d.ValidFrom<=@PriceDate AND d.ValidUntil>=@PriceDate ORDER BY d.ValidFrom DESC,d.Id DESC),(SELECT CASE WHEN c.Category=N'Distributor' THEN p.DistributorPrice WHEN c.Category=N'Retail' THEN p.RetailPrice ELSE p.DealerPrice END FROM dbo.DealerCustomer c JOIN dbo.FinishedProduct p ON p.Id=@ProductId WHERE c.Id=@CustomerId),(SELECT p.StandardPrice FROM dbo.FinishedProduct p WHERE p.Id=@ProductId))",new{CustomerId=customerId,ProductId=productId,PriceDate=priceDate});
  return resolved??0;
 }
 public Task<ApiResponse<JsonElement>> GetQuotations(SalesQuotationListRequest r)=>List("dbo.USP_SALESQUOTATION_LIST",r);
 public async Task<ApiResponse<JsonElement>> CreateQuotation(SalesQuotationInsertRequest r,long? u){var resolved=await ResolveRate(r.CustomerId,r.ProductId,r.QuotationDate,r.Rate);return await Mutate("dbo.USP_SALESQUOTATION_INSERT",Output(new{r.QuotationDate,r.CustomerId,r.ProductId,r.Quantity,Rate=resolved,r.DiscountPercent,r.ValidUntil,r.Remarks,UserId=u}));}
 public Task<ApiResponse<JsonElement>> ChangeQuotationStatus(SalesQuotationStatusRequest r,long? u)=>Mutate("dbo.USP_SALESQUOTATION_STATUS",Output(new{r.Id,r.Status,UserId=u}),false);
 public Task<ApiResponse<JsonElement>> GetOrders(SalesOrderListRequest r)=>List("dbo.USP_SALESORDER_LIST",r);
 public async Task<ApiResponse<JsonElement>> CreateOrder(SalesOrderInsertRequest r,long? u){var resolved=await ResolveRate(r.CustomerId,r.ProductId,r.OrderDate,r.Rate);return await Mutate("dbo.USP_SALESORDER_INSERT",Output(new{r.OrderDate,r.CustomerId,r.ProductId,r.Quantity,Rate=resolved,r.DiscountPercent,r.DeliveryDate,r.Remarks,UserId=u}));}
 public Task<ApiResponse<JsonElement>> ConvertQuotation(SalesOrderFromQuoteRequest r,long? u)=>Mutate("dbo.USP_SALESORDER_FROM_QUOTE",Output(new{r.QuoteId,r.DeliveryDate,UserId=u}));
 public Task<ApiResponse<JsonElement>> ChangeOrderStatus(SalesOrderStatusRequest r,long? u)=>Mutate("dbo.USP_SALESORDER_STATUS",Output(new{r.Id,r.Status,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetInvoices(SalesInvoiceListRequest r)=>List("dbo.USP_SALESINVOICE_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateInvoice(SalesInvoiceInsertRequest r,long? u)=>Mutate("dbo.USP_SALESINVOICE_INSERT",Output(new{r.InvoiceDate,r.SalesOrderId,r.BranchId,r.Quantity,r.ReceivableAccountId,r.SalesAccountId,r.TaxAccountId,r.BillingAddress,r.ShippingAddress,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetReceipts(SalesReceiptListRequest r)=>List("dbo.USP_SALESRECEIPT_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateReceipt(SalesReceiptInsertRequest r,long? u)=>Mutate("dbo.USP_SALESRECEIPT_INSERT",Output(new{r.ReceiptDate,r.SalesInvoiceId,r.PaymentMode,r.Amount,r.PaymentAccountId,r.ReceivableAccountId,r.Reference,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetDeliveryChallans(DeliveryChallanListRequest r)=>List("dbo.USP_DELIVERYCHALLAN_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateDeliveryChallan(DeliveryChallanInsertRequest r,long? u)=>Mutate("dbo.USP_DELIVERYCHALLAN_INSERT",Output(new{r.ChallanDate,r.SalesOrderId,r.SalesInvoiceId,r.Quantity,r.TransportName,r.LRNumber,r.VehicleNumber,r.ParcelCount,r.WeightKg,r.FreightAmount,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetSalesReturns(SalesReturnListRequest r)=>List("dbo.USP_SALESRETURN_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateSalesReturn(SalesReturnInsertRequest r,long? u)=>Mutate("dbo.USP_SALESRETURN_INSERT",Output(new{r.ReturnDate,r.DeliveryChallanId,r.Quantity,r.Condition,r.Reason,r.Remarks,UserId=u}));
 public Task<ApiResponse<JsonElement>> GetDealerPrices(DealerPriceListRequest r)=>List("dbo.USP_DEALERPRICELIST_LIST",r);
 public Task<ApiResponse<JsonElement>> CreateDealerPrice(DealerPriceInsertRequest r,long? u)=>Mutate("dbo.USP_DEALERPRICELIST_INSERT",Output(new{r.CustomerId,r.ProductId,r.Rate,r.DiscountPercent,r.ValidFrom,r.ValidUntil,r.Remarks,r.Status,UserId=u}));
 public Task<ApiResponse<JsonElement>> UpdateDealerPrice(DealerPriceUpdateRequest r,long? u)=>Mutate("dbo.USP_DEALERPRICELIST_UPDATE",Output(new{r.Id,r.Rate,r.DiscountPercent,r.ValidFrom,r.ValidUntil,r.Remarks,r.Status,UserId=u}),false);
 public Task<ApiResponse<JsonElement>> GetPaymentFollowUps(PaymentFollowUpListRequest r)=>List("dbo.USP_PAYMENTFOLLOWUP_LIST",r);
 public Task<ApiResponse<JsonElement>> CreatePaymentFollowUp(PaymentFollowUpInsertRequest r,long? u)=>Mutate("dbo.USP_PAYMENTFOLLOWUP_INSERT",Output(new{r.CustomerId,r.FollowUpDate,r.PromisedDate,r.PromisedAmount,r.Note,r.Status,UserId=u}));
 public Task<ApiResponse<JsonElement>> UpdatePaymentFollowUp(PaymentFollowUpUpdateRequest r,long? u)=>Mutate("dbo.USP_PAYMENTFOLLOWUP_UPDATE",Output(new{r.Id,r.PromisedDate,r.PromisedAmount,r.Note,r.Status,UserId=u}),false);
 public async Task<ApiResponse<JsonElement>> CreatePosSale(PosSaleInsertRequest r,long? u){var resolved=await ResolveRate(r.CustomerId,r.ProductId,r.InvoiceDate,r.Rate);return await Mutate("dbo.USP_POSSALE_INSERT",Output(new{r.InvoiceDate,r.BranchId,r.CustomerId,r.ProductId,r.Quantity,Rate=resolved,r.DiscountPercent,r.Barcode,r.PaymentMode,r.PaidAmount,r.PaymentAccountId,r.ReceivableAccountId,r.SalesAccountId,r.TaxAccountId,r.Reference,r.Remarks,UserId=u}));}
 public async Task<ApiResponse<JsonElement>> ResolveSalesPrice(SalesPriceResolveRequest r)
 {
  await using var db=DBConnection.CreateConnection();
  var row=await db.QuerySingleOrDefaultAsync<dynamic>("SELECT TOP 1 @CustomerId AS customerId,@ProductId AS productId,COALESCE((SELECT TOP 1 d.Rate FROM dbo.DealerPriceList d WHERE d.CustomerId=@CustomerId AND d.ProductId=@ProductId AND d.Status=N'Active' AND d.IsDeleted=0 AND d.ValidFrom<=@PriceDate AND d.ValidUntil>=@PriceDate ORDER BY d.ValidFrom DESC,d.Id DESC),(SELECT CASE WHEN c.Category=N'Distributor' THEN p.DistributorPrice WHEN c.Category=N'Retail' THEN p.RetailPrice ELSE p.DealerPrice END FROM dbo.DealerCustomer c JOIN dbo.FinishedProduct p ON p.Id=@ProductId WHERE c.Id=@CustomerId AND c.IsDeleted=0),(SELECT StandardPrice FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0)) AS rate,(SELECT CASE WHEN c.Category=N'Distributor' THEN N'Category - Distributor' WHEN c.Category=N'Retail' THEN N'Category - Retail' ELSE N'Category - Dealer' END FROM dbo.DealerCustomer c WHERE c.Id=@CustomerId) AS source",new{r.CustomerId,r.ProductId,r.PriceDate});
  return new("Sales price resolved.",200,Json(JsonSerializer.Serialize(row)));
 }
}
