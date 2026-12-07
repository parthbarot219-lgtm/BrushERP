CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEINVOICE_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder p ON p.Id=i.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=p.SupplierId WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT i.Id AS id,i.PurchaseOrderId AS purchaseOrderId,i.InvoiceNumber AS invoiceNumber,i.InvoiceDate AS invoiceDate,i.BilledQuantity AS billedQuantity,i.Rate AS rate,i.GstPercent AS gstPercent,i.TaxableAmount AS taxableAmount,i.TaxAmount AS taxAmount,i.TotalAmount AS totalAmount,i.DueDate AS dueDate,s.Id AS supplierId,s.Name AS supplierName,COALESCE(pay.PaidAmount,0) AS paidAmount,COALESCE(ret.DebitAmount,0) AS debitAmount,i.TotalAmount-COALESCE(pay.PaidAmount,0)-COALESCE(ret.DebitAmount,0) AS balance,CASE WHEN i.TotalAmount<=COALESCE(pay.PaidAmount,0)+COALESCE(ret.DebitAmount,0) THEN N'Paid' WHEN COALESCE(pay.PaidAmount,0)+COALESCE(ret.DebitAmount,0)>0 THEN N'Partly Paid' ELSE N'Unpaid' END AS paymentStatus,posting.VoucherNumbers AS voucherNumbers FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder p ON p.Id=i.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=p.SupplierId OUTER APPLY(SELECT SUM(Amount) AS PaidAmount FROM dbo.SupplierPayment WHERE PurchaseInvoiceId=i.Id) pay OUTER APPLY(SELECT SUM(DebitAmount) AS DebitAmount FROM dbo.PurchaseReturn WHERE PurchaseInvoiceId=i.Id) ret OUTER APPLY(SELECT STRING_AGG(v.VoucherNumber,N', ') AS VoucherNumbers FROM dbo.AccountingVoucher v WHERE v.SourceModule=N'PurchaseInvoice' AND v.SourceRecordId=i.Id) posting WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%' ORDER BY i.InvoiceDate DESC,i.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Purchase invoices loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEINVOICE_INSERT
 @PurchaseOrderId BIGINT,@InvoiceNumber NVARCHAR(80),@InvoiceDate DATE,@BilledQuantity DECIMAL(18,3),@Rate DECIMAL(18,4),@GstPercent DECIMAL(5,2),@InventoryAccountId BIGINT,@InputTaxAccountId BIGINT,@PayableAccountId BIGINT,@DueDate DATE=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @BilledQuantity<=0 OR @Rate<0 OR @GstPercent NOT BETWEEN 0 AND 100 OR NULLIF(LTRIM(RTRIM(@InvoiceNumber)),N'') IS NULL THROW 50231,N'Invoice number, quantity, rate or GST value is invalid.',1;
  IF @DueDate IS NOT NULL AND @DueDate<@InvoiceDate THROW 50232,N'Due date cannot be before invoice date.',1;
  BEGIN TRANSACTION;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@InventoryAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50251,N'Select an active inventory asset account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@InputTaxAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50252,N'Select an active input tax asset account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PayableAccountId AND AccountGroup=N'Liabilities' AND Status=N'Active' AND IsDeleted=0) THROW 50253,N'Select an active supplier payable liability account.',1;
  IF @InventoryAccountId=@InputTaxAccountId THROW 50254,N'Inventory and input tax accounts must be different.',1;
  DECLARE @SupplierId BIGINT,@Accepted DECIMAL(18,3),@AlreadyBilled DECIMAL(18,3),@OrderDate DATE,@Taxable DECIMAL(18,2),@Tax DECIMAL(18,2),@Total DECIMAL(18,2);
  SELECT @SupplierId=s.Id,@OrderDate=p.OrderDate FROM dbo.PurchaseOrder p WITH(UPDLOCK,HOLDLOCK) JOIN dbo.Supplier s WITH(UPDLOCK,HOLDLOCK) ON s.Id=p.SupplierId WHERE p.Id=@PurchaseOrderId AND p.IsDeleted=0 AND p.Status=N'Approved';
  IF @SupplierId IS NULL THROW 50233,N'Invoice requires an approved purchase order.',1;
  IF @InvoiceDate<@OrderDate THROW 50235,N'Invoice date cannot be before the purchase order date.',1;
  SELECT @Accepted=COALESCE(SUM(g.AcceptedQuantity),0)-COALESCE((SELECT SUM(Quantity) FROM dbo.PurchaseReturn WHERE PurchaseOrderId=@PurchaseOrderId),0) FROM dbo.PurchaseGRN g WITH(UPDLOCK,HOLDLOCK) WHERE g.PurchaseOrderId=@PurchaseOrderId;
  SELECT @AlreadyBilled=COALESCE(SUM(BilledQuantity),0) FROM dbo.PurchaseInvoice WITH(UPDLOCK,HOLDLOCK) WHERE PurchaseOrderId=@PurchaseOrderId;
  IF @BilledQuantity+@AlreadyBilled>@Accepted THROW 50234,N'Billed quantity cannot exceed accepted GRN quantity not yet invoiced.',1;
  SET @Taxable=ROUND(@BilledQuantity*@Rate,2); SET @Tax=ROUND(@Taxable*@GstPercent/100,2); SET @Total=@Taxable+@Tax;
  INSERT dbo.PurchaseInvoice(PurchaseOrderId,InvoiceNumber,InvoiceDate,BilledQuantity,Rate,GstPercent,TaxableAmount,TaxAmount,TotalAmount,DueDate,InventoryAccountId,InputTaxAccountId,PayableAccountId,CreatedBy) VALUES(@PurchaseOrderId,LTRIM(RTRIM(@InvoiceNumber)),@InvoiceDate,@BilledQuantity,@Rate,@GstPercent,@Taxable,@Tax,@Total,@DueDate,@InventoryAccountId,@InputTaxAccountId,@PayableAccountId,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  IF @Taxable>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @InvoiceDate,N'Purchase',@InventoryAccountId,@PayableAccountId,@Taxable,CONCAT(N'Purchase invoice ',InvoiceNumber),InvoiceNumber,N'PurchaseInvoice',@ReturnId,N'Inventory',@UserId FROM dbo.PurchaseInvoice WHERE Id=@ReturnId;
  IF @Tax>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @InvoiceDate,N'Purchase',@InputTaxAccountId,@PayableAccountId,@Tax,CONCAT(N'Input GST · ',InvoiceNumber),InvoiceNumber,N'PurchaseInvoice',@ReturnId,N'InputTax',@UserId FROM dbo.PurchaseInvoice WHERE Id=@ReturnId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseInvoice',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @PurchaseOrderId AS purchaseOrderId,@InvoiceNumber AS invoiceNumber,@Total AS totalAmount FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Purchase invoice saved.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO
