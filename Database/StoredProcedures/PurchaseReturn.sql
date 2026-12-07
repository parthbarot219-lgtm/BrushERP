CREATE OR ALTER PROCEDURE dbo.USP_PURCHASERETURN_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PurchaseReturn r JOIN dbo.PurchaseOrder p ON p.Id=r.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=p.SupplierId JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR r.Reason LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT r.Id AS id,r.ReturnDate AS returnDate,r.PurchaseOrderId AS purchaseOrderId,r.PurchaseInvoiceId AS purchaseInvoiceId,r.Quantity AS quantity,r.Reason AS reason,r.TaxableAmount AS taxableAmount,r.TaxAmount AS taxAmount,r.DebitAmount AS debitAmount,r.Remarks AS remarks,r.MovementId AS movementId,s.Name AS supplierName,m.Name AS materialName,m.Code AS materialCode,m.Unit AS unit,i.InvoiceNumber AS invoiceNumber,(SELECT STRING_AGG(v.VoucherNumber,N', ') FROM dbo.AccountingVoucher v WHERE v.SourceModule=N'PurchaseReturn' AND v.SourceRecordId=r.Id) AS voucherNumbers FROM dbo.PurchaseReturn r JOIN dbo.PurchaseOrder p ON p.Id=r.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=p.SupplierId JOIN dbo.RawMaterial m ON m.Id=p.MaterialId LEFT JOIN dbo.PurchaseInvoice i ON i.Id=r.PurchaseInvoiceId WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR r.Reason LIKE N'%'+@SearchValue+N'%' ORDER BY r.ReturnDate DESC,r.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Purchase returns loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASERETURN_INSERT
 @ReturnDate DATE,@PurchaseOrderId BIGINT,@PurchaseInvoiceId BIGINT=NULL,@Quantity DECIMAL(18,3),@Reason NVARCHAR(20),@InventoryAccountId BIGINT,@InputTaxAccountId BIGINT,@PayableAccountId BIGINT,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 OR @Reason NOT IN(N'Quality',N'Damaged',N'Wrong item',N'Excess') THROW 50251,N'Return quantity or reason is invalid.',1;
  BEGIN TRANSACTION;
  DECLARE @MaterialId BIGINT,@Rate DECIMAL(18,4),@GstPercent DECIMAL(5,2),@Status NVARCHAR(12),@OrderDate DATE,@Accepted DECIMAL(18,3),@AlreadyReturned DECIMAL(18,3),@InvoiceDate DATE,@InvoiceQuantity DECIMAL(18,3),@InvoiceReturned DECIMAL(18,3),@Taxable DECIMAL(18,2),@Tax DECIMAL(18,2),@Debit DECIMAL(18,2),@StorageLocation NVARCHAR(120),@MovementId BIGINT,@MovementMessage NVARCHAR(4000),@MovementSucceeded BIT,@MovementReference NVARCHAR(120),@ResolvedInventoryAccountId BIGINT=@InventoryAccountId,@ResolvedInputTaxAccountId BIGINT=@InputTaxAccountId,@ResolvedPayableAccountId BIGINT=@PayableAccountId;
  SELECT @MaterialId=p.MaterialId,@Rate=p.Rate,@Status=p.Status,@OrderDate=p.OrderDate,@GstPercent=m.GstPercent,@StorageLocation=m.StorageLocation FROM dbo.PurchaseOrder p WITH(UPDLOCK,HOLDLOCK) JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE p.Id=@PurchaseOrderId AND p.IsDeleted=0;
  IF @MaterialId IS NULL OR @Status<>N'Approved' THROW 50252,N'Return requires an approved purchase order.',1;
  IF @ReturnDate<@OrderDate THROW 50253,N'Return date cannot be before purchase order date.',1;
  SELECT @Accepted=COALESCE(SUM(AcceptedQuantity),0) FROM dbo.PurchaseGRN WHERE PurchaseOrderId=@PurchaseOrderId;
  SELECT @AlreadyReturned=COALESCE(SUM(Quantity),0) FROM dbo.PurchaseReturn WITH(UPDLOCK,HOLDLOCK) WHERE PurchaseOrderId=@PurchaseOrderId;
  IF @Quantity+@AlreadyReturned>@Accepted THROW 50254,N'Returned quantity exceeds accepted goods not yet returned.',1;
  IF @PurchaseInvoiceId IS NOT NULL
  BEGIN
   SELECT @InvoiceDate=InvoiceDate,@InvoiceQuantity=BilledQuantity,@Rate=Rate,@GstPercent=GstPercent,@ResolvedInventoryAccountId=COALESCE(InventoryAccountId,@ResolvedInventoryAccountId),@ResolvedInputTaxAccountId=COALESCE(InputTaxAccountId,@ResolvedInputTaxAccountId),@ResolvedPayableAccountId=COALESCE(PayableAccountId,@ResolvedPayableAccountId) FROM dbo.PurchaseInvoice WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PurchaseInvoiceId AND PurchaseOrderId=@PurchaseOrderId;
   IF @InvoiceDate IS NULL THROW 50255,N'Invoice does not belong to the selected purchase order.',1;
   IF @ReturnDate<@InvoiceDate THROW 50256,N'Return date cannot be before the linked invoice date.',1;
   SELECT @InvoiceReturned=COALESCE(SUM(Quantity),0) FROM dbo.PurchaseReturn WITH(UPDLOCK,HOLDLOCK) WHERE PurchaseInvoiceId=@PurchaseInvoiceId;
   IF @Quantity+@InvoiceReturned>@InvoiceQuantity THROW 50257,N'Returned quantity exceeds the linked invoice quantity remaining.',1;
  END
  SET @Taxable=ROUND(@Quantity*@Rate,2); SET @Tax=ROUND(@Taxable*@GstPercent/100,2); SET @Debit=@Taxable+@Tax;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ResolvedInventoryAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50259,N'Select an active inventory asset account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ResolvedInputTaxAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50260,N'Select an active input tax asset account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ResolvedPayableAccountId AND AccountGroup=N'Liabilities' AND Status=N'Active' AND IsDeleted=0) THROW 50261,N'Select an active supplier payable liability account.',1;
  IF @ResolvedInventoryAccountId=@ResolvedInputTaxAccountId THROW 50262,N'Inventory and input tax accounts must be different.',1;
  INSERT dbo.PurchaseReturn(ReturnDate,PurchaseOrderId,PurchaseInvoiceId,Quantity,Reason,Rate,GstPercent,TaxableAmount,TaxAmount,DebitAmount,Remarks,MovementId,InventoryAccountId,InputTaxAccountId,PayableAccountId,CreatedBy) VALUES(@ReturnDate,@PurchaseOrderId,@PurchaseInvoiceId,@Quantity,@Reason,@Rate,@GstPercent,@Taxable,@Tax,@Debit,NULLIF(@Remarks,N''),NULL,@ResolvedInventoryAccountId,@ResolvedInputTaxAccountId,@ResolvedPayableAccountId,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  SET @MovementReference=N'PR-'+CONVERT(NVARCHAR(30),@ReturnId);
  EXEC dbo.USP_RAWMATERIALMOVEMENT_INSERT @MaterialId=@MaterialId,@MovementDate=@ReturnDate,@MovementType=N'Return to Supplier',@Quantity=@Quantity,@Rate=@Rate,@Reference=@MovementReference,@FromLocation=@StorageLocation,@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementSucceeded OUTPUT;
  IF @MovementSucceeded=0 THROW 50258,@MovementMessage,1;
  UPDATE dbo.PurchaseReturn SET MovementId=@MovementId WHERE Id=@ReturnId;
  IF @Taxable>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @ReturnDate,N'Debit Note',@ResolvedPayableAccountId,@ResolvedInventoryAccountId,@Taxable,CONCAT(N'Purchase return inventory reversal · PR-',@ReturnId),CONCAT(N'PR-',@ReturnId),N'PurchaseReturn',@ReturnId,N'Inventory',@UserId;
  IF @Tax>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @ReturnDate,N'Debit Note',@ResolvedPayableAccountId,@ResolvedInputTaxAccountId,@Tax,CONCAT(N'Purchase return input tax reversal · PR-',@ReturnId),CONCAT(N'PR-',@ReturnId),N'PurchaseReturn',@ReturnId,N'InputTax',@UserId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseReturn',CONVERT(NVARCHAR(120),@ReturnId),N'DebitNote',(SELECT @PurchaseOrderId AS purchaseOrderId,@Quantity AS quantity,@Debit AS debitAmount,@MovementId AS movementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Purchase return and debit note recorded.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO
