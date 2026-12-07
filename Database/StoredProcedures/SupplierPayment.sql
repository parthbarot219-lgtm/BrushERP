CREATE OR ALTER PROCEDURE dbo.USP_SUPPLIERPAYMENT_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.SupplierPayment p JOIN dbo.Supplier s ON s.Id=p.SupplierId LEFT JOIN dbo.PurchaseInvoice i ON i.Id=p.PurchaseInvoiceId WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR p.Reference LIKE N'%'+@SearchValue+N'%' OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT p.Id AS id,p.PaymentDate AS paymentDate,p.SupplierId AS supplierId,s.Name AS supplierName,p.PurchaseInvoiceId AS purchaseInvoiceId,i.InvoiceNumber AS invoiceNumber,p.Mode AS mode,p.Amount AS amount,p.PaymentAccountId AS paymentAccountId,pa.Code AS paymentAccountCode,p.PayableAccountId AS payableAccountId,la.Code AS payableAccountCode,v.VoucherNumber AS voucherNumber,p.Reference AS reference,p.Remarks AS remarks FROM dbo.SupplierPayment p JOIN dbo.Supplier s ON s.Id=p.SupplierId LEFT JOIN dbo.PurchaseInvoice i ON i.Id=p.PurchaseInvoiceId LEFT JOIN dbo.ChartOfAccount pa ON pa.Id=p.PaymentAccountId LEFT JOIN dbo.ChartOfAccount la ON la.Id=p.PayableAccountId LEFT JOIN dbo.AccountingVoucher v ON v.SourceModule=N'SupplierPayment' AND v.SourceRecordId=p.Id WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR p.Reference LIKE N'%'+@SearchValue+N'%' OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%' ORDER BY p.PaymentDate DESC,p.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Supplier payments loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_SUPPLIERPAYMENT_INSERT
 @PaymentDate DATE,@SupplierId BIGINT,@PurchaseInvoiceId BIGINT=NULL,@Mode NVARCHAR(20),@Amount DECIMAL(18,2),@PaymentAccountId BIGINT,@PayableAccountId BIGINT,@Reference NVARCHAR(120)=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Amount<=0 THROW 50241,N'Payment amount must be greater than zero.',1;
  IF @Mode NOT IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque') THROW 50242,N'Select a supported supplier payment mode.',1;
  IF @PaymentAccountId=@PayableAccountId THROW 50248,N'Payment and payable accounts must be different.',1;
  BEGIN TRANSACTION;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PaymentAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50249,N'Select an active cash, bank, or other asset account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PayableAccountId AND AccountGroup=N'Liabilities' AND Status=N'Active' AND IsDeleted=0) THROW 50250,N'Select an active supplier payable liability account.',1;
  DECLARE @Opening DECIMAL(18,2),@Outstanding DECIMAL(18,2),@InvoiceBalance DECIMAL(18,2),@InvoiceSupplier BIGINT;
  SELECT @Opening=OpeningBalance FROM dbo.Supplier WITH(UPDLOCK,HOLDLOCK) WHERE Id=@SupplierId AND IsDeleted=0 AND Status=N'Active';
  IF @Opening IS NULL THROW 50243,N'Supplier was not found or is inactive.',1;
  IF @PurchaseInvoiceId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder o ON o.Id=i.PurchaseOrderId WHERE i.Id=@PurchaseInvoiceId AND @PaymentDate>=i.InvoiceDate) THROW 50247,N'Payment date cannot be before the selected invoice date.',1;
  IF @PurchaseInvoiceId IS NOT NULL
  BEGIN
   SELECT @InvoiceSupplier=p.SupplierId,@InvoiceBalance=i.TotalAmount-COALESCE(pay.PaidAmount,0)-COALESCE(ret.DebitAmount,0) FROM dbo.PurchaseInvoice i WITH(UPDLOCK,HOLDLOCK) JOIN dbo.PurchaseOrder p ON p.Id=i.PurchaseOrderId OUTER APPLY(SELECT SUM(Amount) AS PaidAmount FROM dbo.SupplierPayment WHERE PurchaseInvoiceId=i.Id) pay OUTER APPLY(SELECT SUM(DebitAmount) AS DebitAmount FROM dbo.PurchaseReturn WHERE PurchaseInvoiceId=i.Id) ret WHERE i.Id=@PurchaseInvoiceId;
   IF @InvoiceSupplier IS NULL OR @InvoiceSupplier<>@SupplierId THROW 50244,N'Invoice does not belong to the selected supplier.',1;
   IF @Amount>@InvoiceBalance THROW 50245,N'Payment exceeds the invoice balance.',1;
  END
  ELSE
  BEGIN
   SELECT @Outstanding=@Opening+COALESCE(SUM(i.TotalAmount),0)-COALESCE((SELECT SUM(DebitAmount) FROM dbo.PurchaseReturn r JOIN dbo.PurchaseOrder x ON x.Id=r.PurchaseOrderId WHERE x.SupplierId=@SupplierId),0)-COALESCE((SELECT SUM(Amount) FROM dbo.SupplierPayment WHERE SupplierId=@SupplierId),0) FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder o ON o.Id=i.PurchaseOrderId WHERE o.SupplierId=@SupplierId;
   IF @Amount>@Outstanding THROW 50246,N'Payment exceeds supplier outstanding balance.',1;
  END
  INSERT dbo.SupplierPayment(PaymentDate,SupplierId,PurchaseInvoiceId,Mode,Amount,PaymentAccountId,PayableAccountId,Reference,Remarks,CreatedBy) VALUES(@PaymentDate,@SupplierId,@PurchaseInvoiceId,@Mode,@Amount,@PaymentAccountId,@PayableAccountId,NULLIF(@Reference,N''),NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @PaymentDate,N'Payment',@PayableAccountId,@PaymentAccountId,@Amount,LEFT(CONCAT(N'Supplier payment ',COALESCE((SELECT InvoiceNumber FROM dbo.PurchaseInvoice WHERE Id=@PurchaseInvoiceId),CONCAT(N'SPM-',@ReturnId))),300),CONCAT(N'SPM-',@ReturnId),N'SupplierPayment',@ReturnId,N'Primary',@UserId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SupplierPayment',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @SupplierId AS supplierId,@PurchaseInvoiceId AS invoiceId,@Amount AS amount,@Mode AS mode FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Supplier payment saved.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO
