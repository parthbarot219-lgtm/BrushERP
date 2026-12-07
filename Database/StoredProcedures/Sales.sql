CREATE OR ALTER PROCEDURE dbo.USP_SALESQUOTATION_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.SalesQuotation q JOIN dbo.DealerCustomer c ON c.Id=q.CustomerId JOIN dbo.FinishedProduct p ON p.Id=q.ProductId WHERE @SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),q.Id) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT q.Id AS id,q.QuotationDate AS quotationDate,q.CustomerId AS customerId,c.Code AS customerCode,c.BusinessName AS customerName,q.ProductId AS productId,p.Code AS productCode,p.Name AS productName,q.Quantity AS quantity,q.Rate AS rate,q.DiscountPercent AS discountPercent,CONVERT(DECIMAL(18,2),q.Quantity*q.Rate*(1-q.DiscountPercent/100)) AS lineTotal,q.ValidUntil AS validUntil,CASE WHEN q.Status=N'Open' AND q.ValidUntil<CONVERT(DATE,GETDATE()) THEN N'Expired' ELSE q.Status END AS status,q.Remarks AS remarks FROM dbo.SalesQuotation q JOIN dbo.DealerCustomer c ON c.Id=q.CustomerId JOIN dbo.FinishedProduct p ON p.Id=q.ProductId WHERE @SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),q.Id) LIKE N'%'+@SearchValue+N'%' ORDER BY q.QuotationDate DESC,q.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Sales quotations loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESRETURN_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.SalesReturn r JOIN dbo.DealerCustomer c ON c.Id=r.CustomerId JOIN dbo.FinishedProduct p ON p.Id=r.ProductId JOIN dbo.SalesInvoice i ON i.Id=r.SalesInvoiceId JOIN dbo.DeliveryChallan d ON d.Id=r.DeliveryChallanId WHERE @SearchValue IS NULL OR r.CreditNoteNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%' OR d.ChallanNumber LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT r.Id AS id,r.CreditNoteNumber AS creditNoteNumber,r.ReturnDate AS returnDate,r.DeliveryChallanId AS deliveryChallanId,d.ChallanNumber AS challanNumber,r.SalesInvoiceId AS salesInvoiceId,i.InvoiceNumber AS invoiceNumber,r.CustomerId AS customerId,c.Code AS customerCode,c.BusinessName AS customerName,r.ProductId AS productId,p.Code AS productCode,p.Name AS productName,r.Quantity AS quantity,r.Condition AS condition,r.Reason AS reason,r.Subtotal AS subtotal,r.DiscountAmount AS discountAmount,r.TaxableValue AS taxableValue,r.CgstAmount AS cgstAmount,r.SgstAmount AS sgstAmount,r.IgstAmount AS igstAmount,r.CreditAmount AS creditAmount,r.MovementId AS movementId,r.Remarks AS remarks FROM dbo.SalesReturn r JOIN dbo.DealerCustomer c ON c.Id=r.CustomerId JOIN dbo.FinishedProduct p ON p.Id=r.ProductId JOIN dbo.SalesInvoice i ON i.Id=r.SalesInvoiceId JOIN dbo.DeliveryChallan d ON d.Id=r.DeliveryChallanId WHERE @SearchValue IS NULL OR r.CreditNoteNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%' OR d.ChallanNumber LIKE N'%'+@SearchValue+N'%' ORDER BY r.ReturnDate DESC,r.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Sales returns loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESRETURN_INSERT
 @ReturnDate DATE,@DeliveryChallanId BIGINT,@Quantity DECIMAL(18,3),@Condition NVARCHAR(10),@Reason NVARCHAR(20),@ReceivableAccountId BIGINT,@SalesAccountId BIGINT,@TaxAccountId BIGINT,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 THROW 50661,N'Return quantity must be greater than zero.',1;
  IF @Condition NOT IN(N'Good',N'Damaged') THROW 50662,N'Select whether returned goods are Good or Damaged.',1;
  IF @Reason NOT IN(N'Quality',N'Damaged',N'Wrong item',N'Excess',N'Other') THROW 50663,N'Select a valid return reason.',1;
  BEGIN TRANSACTION;
    DECLARE @InvoiceId BIGINT,@CustomerId BIGINT,@ProductId BIGINT,@OrderId BIGINT,@ChallanQuantity DECIMAL(18,3),@ChallanDate DATE,@InvoiceDate DATE,@PriorReturns DECIMAL(18,3),@InvoiceQuantity DECIMAL(18,3),@Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),@GstPercent DECIMAL(5,2),@GstType NVARCHAR(16),@InvoiceTotal DECIMAL(18,2),@Paid DECIMAL(18,2),@PriorCredit DECIMAL(18,2),@Subtotal DECIMAL(18,2),@Discount DECIMAL(18,2),@Taxable DECIMAL(18,2),@Tax DECIMAL(18,2),@Cgst DECIMAL(18,2)=0,@Sgst DECIMAL(18,2)=0,@Igst DECIMAL(18,2)=0,@Credit DECIMAL(18,2),@MovementId BIGINT,@MoveMessage NVARCHAR(4000),@MoveOk BIT,@Reference NVARCHAR(120),@TotalCredit DECIMAL(18,2),@Balance DECIMAL(18,2),@CustomerCredit DECIMAL(18,2);
  SELECT @InvoiceId=d.SalesInvoiceId,@CustomerId=d.CustomerId,@ProductId=d.ProductId,@OrderId=d.SalesOrderId,@ChallanQuantity=d.Quantity,@ChallanDate=d.ChallanDate FROM dbo.DeliveryChallan d WITH(UPDLOCK,HOLDLOCK) WHERE d.Id=@DeliveryChallanId;
  IF @InvoiceId IS NULL THROW 50664,N'Delivery challan was not found.',1;
  IF @ReturnDate<@ChallanDate THROW 50665,N'Return date cannot be before dispatch date.',1;
  SELECT @PriorReturns=COALESCE(SUM(Quantity),0) FROM dbo.SalesReturn WITH(UPDLOCK,HOLDLOCK) WHERE DeliveryChallanId=@DeliveryChallanId;
  IF @Quantity>@ChallanQuantity-@PriorReturns THROW 50666,N'Return quantity exceeds this challan’s unreturned quantity.',1;
    SELECT @InvoiceDate=InvoiceDate,@InvoiceQuantity=Quantity,@Rate=Rate,@DiscountPercent=DiscountPercent,@GstPercent=GstPercent,@GstType=GstType,@InvoiceTotal=InvoiceTotal,@Paid=PaidAmount,@PriorCredit=CreditNoteAmount,@ReceivableAccountId=COALESCE(ReceivableAccountId,@ReceivableAccountId),@SalesAccountId=COALESCE(SalesAccountId,@SalesAccountId),@TaxAccountId=COALESCE(TaxAccountId,@TaxAccountId) FROM dbo.SalesInvoice WITH(UPDLOCK,HOLDLOCK) WHERE Id=@InvoiceId AND CustomerId=@CustomerId AND ProductId=@ProductId AND SalesOrderId=@OrderId;
  IF @InvoiceDate IS NULL THROW 50667,N'The challan does not match its sales invoice.',1;
  IF @ReturnDate<@InvoiceDate THROW 50668,N'Return date cannot be before invoice date.',1;
  SET @Subtotal=ROUND(@Quantity*@Rate,2);SET @Discount=ROUND(@Subtotal*@DiscountPercent/100.0,2);SET @Taxable=@Subtotal-@Discount;SET @Tax=ROUND(@Taxable*@GstPercent/100.0,2);
  IF @GstType=N'Intra-State' BEGIN SET @Cgst=ROUND(@Tax/2.0,2);SET @Sgst=@Tax-@Cgst;END ELSE SET @Igst=@Tax;
  SET @Credit=@Taxable+@Tax;
    IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ReceivableAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50671,N'Select an active customer receivable asset account.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@SalesAccountId AND AccountGroup=N'Income' AND Status=N'Active' AND IsDeleted=0) THROW 50672,N'Select an active sales income account.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@TaxAccountId AND AccountGroup=N'Liabilities' AND Status=N'Active' AND IsDeleted=0) THROW 50673,N'Select an active GST output liability account.',1;
  IF @PriorCredit+@Credit>@InvoiceTotal THROW 50669,N'This credit note would exceed the original invoice value.',1;
  SET @Reference=N'SO-'+CONVERT(NVARCHAR(30),@OrderId);SET @MoveMessage=NULL;SET @MoveOk=0;
  EXEC dbo.USP_FINISHEDGOODSMOVEMENT_INSERT @ProductId=@ProductId,@MovementDate=@ReturnDate,@MovementType=N'Sales Return',@Quantity=@Quantity,@Condition=@Condition,@Reference=@Reference,@Remarks=N'Sales return credit note',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MoveMessage OUTPUT,@IsSucceeded=@MoveOk OUTPUT;
  IF @MoveOk=0 THROW 50670,@MoveMessage,1;
    INSERT dbo.SalesReturn(ReturnDate,DeliveryChallanId,SalesInvoiceId,CustomerId,ProductId,Quantity,Condition,Reason,Subtotal,DiscountAmount,TaxableValue,CgstAmount,SgstAmount,IgstAmount,CreditAmount,MovementId,ReceivableAccountId,SalesAccountId,TaxAccountId,Remarks,CreatedBy) VALUES(@ReturnDate,@DeliveryChallanId,@InvoiceId,@CustomerId,@ProductId,@Quantity,@Condition,@Reason,@Subtotal,@Discount,@Taxable,@Cgst,@Sgst,@Igst,@Credit,@MovementId,@ReceivableAccountId,@SalesAccountId,@TaxAccountId,NULLIF(@Remarks,N''),@UserId);
    SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
    IF @Taxable>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @ReturnDate,N'Credit Note',@SalesAccountId,@ReceivableAccountId,@Taxable,CONCAT(N'Sales return revenue reversal · ',CreditNoteNumber),CreditNoteNumber,N'SalesReturn',@ReturnId,N'Revenue',@UserId FROM dbo.SalesReturn WHERE Id=@ReturnId;
    IF @Tax>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @ReturnDate,N'Credit Note',@TaxAccountId,@ReceivableAccountId,@Tax,CONCAT(N'GST output reversal · ',CreditNoteNumber),CreditNoteNumber,N'SalesReturn',@ReturnId,N'Tax',@UserId FROM dbo.SalesReturn WHERE Id=@ReturnId;
    SET @TotalCredit=@PriorCredit+@Credit;SET @Balance=CASE WHEN @InvoiceTotal-@Paid-@TotalCredit>0 THEN @InvoiceTotal-@Paid-@TotalCredit ELSE 0 END;SET @CustomerCredit=CASE WHEN @Paid>@InvoiceTotal-@TotalCredit THEN @Paid-(@InvoiceTotal-@TotalCredit) ELSE 0 END;
  UPDATE dbo.SalesInvoice SET CreditNoteAmount=@TotalCredit,BalanceAmount=@Balance,CustomerCreditAmount=@CustomerCredit,PaymentStatus=CASE WHEN @CustomerCredit>0 OR (@Balance=0 AND @TotalCredit>0) THEN N'Credited' WHEN @Balance=0 THEN N'Paid' WHEN @Paid>0 OR @TotalCredit>0 THEN N'Partial' ELSE N'Unpaid' END WHERE Id=@InvoiceId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesReturn',CONVERT(NVARCHAR(120),@ReturnId),N'CreditNote',(SELECT @InvoiceId AS invoiceId,@DeliveryChallanId AS deliveryChallanId,@Quantity AS quantity,@Condition AS condition,@Reason AS reason,@Credit AS creditAmount,@MovementId AS movementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Sales return posted; credit note and stock update completed.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_DELIVERYCHALLAN_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.DeliveryChallan d JOIN dbo.DealerCustomer c ON c.Id=d.CustomerId JOIN dbo.FinishedProduct p ON p.Id=d.ProductId WHERE @SearchValue IS NULL OR d.ChallanNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR d.VehicleNumber LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),d.SalesOrderId) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT d.Id AS id,d.ChallanNumber AS challanNumber,d.ChallanDate AS challanDate,d.SalesOrderId AS salesOrderId,d.SalesInvoiceId AS salesInvoiceId,i.InvoiceNumber AS invoiceNumber,d.CustomerId AS customerId,c.BusinessName AS customerName,c.Code AS customerCode,d.ProductId AS productId,p.Code AS productCode,p.Name AS productName,d.Quantity AS quantity,d.TransportName AS transportName,d.LRNumber AS lrNumber,d.VehicleNumber AS vehicleNumber,d.ParcelCount AS parcelCount,d.WeightKg AS weightKg,d.FreightAmount AS freightAmount,d.ReservationMovementId AS reservationMovementId,d.OutwardMovementId AS outwardMovementId,d.Remarks AS remarks FROM dbo.DeliveryChallan d JOIN dbo.SalesInvoice i ON i.Id=d.SalesInvoiceId JOIN dbo.DealerCustomer c ON c.Id=d.CustomerId JOIN dbo.FinishedProduct p ON p.Id=d.ProductId WHERE @SearchValue IS NULL OR d.ChallanNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR d.VehicleNumber LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),d.SalesOrderId) LIKE N'%'+@SearchValue+N'%' ORDER BY d.ChallanDate DESC,d.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Delivery challans loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_DELIVERYCHALLAN_INSERT
 @ChallanDate DATE,@SalesOrderId BIGINT,@SalesInvoiceId BIGINT,@Quantity DECIMAL(18,3),@TransportName NVARCHAR(120)=NULL,@LRNumber NVARCHAR(80)=NULL,@VehicleNumber NVARCHAR(30)=NULL,@ParcelCount INT,@WeightKg DECIMAL(18,3)=0,@FreightAmount DECIMAL(18,2)=0,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 OR @ParcelCount<=0 OR @WeightKg<0 OR @FreightAmount<0 THROW 50651,N'Dispatch quantity, parcel count, weight or freight is invalid.',1;
  BEGIN TRANSACTION;
  DECLARE @ProductId BIGINT,@CustomerId BIGINT,@OrderQuantity DECIMAL(18,3),@Dispatched DECIMAL(18,3),@OrderStatus NVARCHAR(24),@InvoiceOrderId BIGINT,@InvoiceQuantity DECIMAL(18,3),@InvoiceDate DATE,@PreviouslyDispatched DECIMAL(18,3),@ReservationMovementId BIGINT,@OutwardMovementId BIGINT,@MovementMessage NVARCHAR(4000),@MovementOk BIT,@Reference NVARCHAR(120);
  SELECT @ProductId=o.ProductId,@CustomerId=o.CustomerId,@OrderQuantity=o.Quantity,@Dispatched=o.DispatchedQuantity,@OrderStatus=o.Status FROM dbo.SalesOrder o WITH(UPDLOCK,HOLDLOCK) WHERE o.Id=@SalesOrderId;
  IF @ProductId IS NULL THROW 50652,N'Sales order was not found.',1;
  IF @OrderStatus<>N'Confirmed' THROW 50653,N'Only confirmed sales orders can be dispatched.',1;
  IF @Quantity>@OrderQuantity-@Dispatched THROW 50654,N'Dispatch quantity exceeds the sales order remaining quantity.',1;
  SELECT @InvoiceOrderId=i.SalesOrderId,@InvoiceQuantity=i.Quantity,@InvoiceDate=i.InvoiceDate FROM dbo.SalesInvoice i WITH(UPDLOCK,HOLDLOCK) WHERE i.Id=@SalesInvoiceId AND i.CustomerId=@CustomerId AND i.ProductId=@ProductId;
  IF @InvoiceOrderId IS NULL OR @InvoiceOrderId<>@SalesOrderId THROW 50655,N'Select an invoice for this sales order and customer.',1;
  IF @ChallanDate<@InvoiceDate THROW 50656,N'Dispatch date cannot be before invoice date.',1;
  SELECT @PreviouslyDispatched=COALESCE(SUM(Quantity),0) FROM dbo.DeliveryChallan WITH(UPDLOCK,HOLDLOCK) WHERE SalesInvoiceId=@SalesInvoiceId;
  IF @Quantity>@InvoiceQuantity-@PreviouslyDispatched THROW 50657,N'Dispatch quantity exceeds the selected invoice’s remaining quantity.',1;
  SET @Reference=N'SO-'+CONVERT(NVARCHAR(30),@SalesOrderId);SET @MovementMessage=NULL;SET @MovementOk=0;
  EXEC dbo.USP_FINISHEDGOODSMOVEMENT_INSERT @ProductId=@ProductId,@MovementDate=@ChallanDate,@MovementType=N'Release Reservation',@Quantity=@Quantity,@Condition=N'NA',@Reference=@Reference,@Remarks=N'Release reservation for dispatch',@UserId=@UserId,@ReturnId=@ReservationMovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementOk OUTPUT;
  IF @MovementOk=0 THROW 50658,@MovementMessage,1;
  SET @MovementMessage=NULL;SET @MovementOk=0;
  EXEC dbo.USP_FINISHEDGOODSMOVEMENT_INSERT @ProductId=@ProductId,@MovementDate=@ChallanDate,@MovementType=N'Outward',@Quantity=@Quantity,@Condition=N'NA',@Reference=@Reference,@Remarks=N'Sales delivery dispatch',@UserId=@UserId,@ReturnId=@OutwardMovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementOk OUTPUT;
  IF @MovementOk=0 THROW 50659,@MovementMessage,1;
  INSERT dbo.DeliveryChallan(ChallanDate,SalesOrderId,SalesInvoiceId,CustomerId,ProductId,Quantity,TransportName,LRNumber,VehicleNumber,ParcelCount,WeightKg,FreightAmount,ReservationMovementId,OutwardMovementId,Remarks,CreatedBy) VALUES(@ChallanDate,@SalesOrderId,@SalesInvoiceId,@CustomerId,@ProductId,@Quantity,NULLIF(@TransportName,N''),NULLIF(@LRNumber,N''),NULLIF(@VehicleNumber,N''),@ParcelCount,@WeightKg,@FreightAmount,@ReservationMovementId,@OutwardMovementId,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  UPDATE dbo.SalesOrder SET DispatchedQuantity=DispatchedQuantity+@Quantity,Status=CASE WHEN DispatchedQuantity+@Quantity=Quantity AND InvoicedQuantity=Quantity THEN N'Completed' ELSE Status END WHERE Id=@SalesOrderId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'DeliveryChallan',CONVERT(NVARCHAR(120),@ReturnId),N'Dispatch',(SELECT @SalesOrderId AS salesOrderId,@SalesInvoiceId AS invoiceId,@Quantity AS quantity,@ReservationMovementId AS reservationMovementId,@OutwardMovementId AS outwardMovementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Delivery challan posted and finished goods dispatched.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESRECEIPT_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.SalesReceipt r JOIN dbo.DealerCustomer c ON c.Id=r.CustomerId WHERE @SearchValue IS NULL OR r.ReceiptNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR r.Reference LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT r.Id AS id,r.ReceiptNumber AS receiptNumber,r.ReceiptDate AS receiptDate,r.CustomerId AS customerId,c.Code AS customerCode,c.BusinessName AS customerName,r.PaymentMode AS paymentMode,r.Amount AS amount,r.PaymentAccountId AS paymentAccountId,pa.Code AS paymentAccountCode,r.ReceivableAccountId AS receivableAccountId,ra.Code AS receivableAccountCode,v.VoucherNumber AS voucherNumber,r.Reference AS reference,r.Remarks AS remarks,(SELECT a.SalesInvoiceId AS salesInvoiceId,i.InvoiceNumber AS invoiceNumber,a.Amount AS amount FROM dbo.SalesReceiptAllocation a JOIN dbo.SalesInvoice i ON i.Id=a.SalesInvoiceId WHERE a.SalesReceiptId=r.Id FOR JSON PATH) AS allocations FROM dbo.SalesReceipt r JOIN dbo.DealerCustomer c ON c.Id=r.CustomerId LEFT JOIN dbo.ChartOfAccount pa ON pa.Id=r.PaymentAccountId LEFT JOIN dbo.ChartOfAccount ra ON ra.Id=r.ReceivableAccountId LEFT JOIN dbo.AccountingVoucher v ON v.SourceModule=N'SalesReceipt' AND v.SourceRecordId=r.Id WHERE @SearchValue IS NULL OR r.ReceiptNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR r.Reference LIKE N'%'+@SearchValue+N'%' ORDER BY r.ReceiptDate DESC,r.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Sales receipts loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESRECEIPT_INSERT
 @ReceiptDate DATE,@SalesInvoiceId BIGINT,@PaymentMode NVARCHAR(20),@Amount DECIMAL(18,2),@PaymentAccountId BIGINT,@ReceivableAccountId BIGINT,@Reference NVARCHAR(120)=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @PaymentMode NOT IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque') THROW 50641,N'Select a supported payment mode.',1;
  IF @Amount<=0 THROW 50642,N'Receipt amount must be greater than zero.',1;
  IF @PaymentAccountId=@ReceivableAccountId THROW 50647,N'Payment and receivable accounts must be different.',1;
  BEGIN TRANSACTION;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PaymentAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50648,N'Select an active cash, bank, or other asset account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ReceivableAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50649,N'Select an active receivables asset account.',1;
  DECLARE @CustomerId BIGINT,@InvoiceDate DATE,@Balance DECIMAL(18,2),@Paid DECIMAL(18,2),@InvoiceTotal DECIMAL(18,2),@InvoiceNumber NVARCHAR(40),@NewBalance DECIMAL(18,2),@NewPaid DECIMAL(18,2);
  SELECT @CustomerId=CustomerId,@InvoiceDate=InvoiceDate,@Balance=BalanceAmount,@Paid=PaidAmount,@InvoiceTotal=InvoiceTotal,@InvoiceNumber=InvoiceNumber FROM dbo.SalesInvoice WITH(UPDLOCK,HOLDLOCK) WHERE Id=@SalesInvoiceId;
  IF @CustomerId IS NULL THROW 50643,N'Sales invoice was not found.',1;
  IF @ReceiptDate<@InvoiceDate THROW 50644,N'Receipt date cannot be before invoice date.',1;
  IF @Balance<=0 THROW 50645,N'This invoice has no outstanding balance.',1;
  IF @Amount>@Balance THROW 50646,N'Receipt amount cannot exceed the invoice balance.',1;
  SET @NewBalance=@Balance-@Amount;SET @NewPaid=@Paid+@Amount;
  INSERT dbo.SalesReceipt(ReceiptDate,CustomerId,PaymentMode,Amount,PaymentAccountId,ReceivableAccountId,Reference,Remarks,CreatedBy) VALUES(@ReceiptDate,@CustomerId,@PaymentMode,@Amount,@PaymentAccountId,@ReceivableAccountId,NULLIF(@Reference,N''),NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.SalesReceiptAllocation(SalesReceiptId,SalesInvoiceId,Amount) VALUES(@ReturnId,@SalesInvoiceId,@Amount);
  UPDATE dbo.SalesInvoice SET PaidAmount=@NewPaid,BalanceAmount=@NewBalance,PaymentStatus=CASE WHEN @NewBalance=0 THEN N'Paid' ELSE N'Partial' END WHERE Id=@SalesInvoiceId;
  INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @ReceiptDate,N'Receipt',@PaymentAccountId,@ReceivableAccountId,@Amount,LEFT(CONCAT(N'Customer receipt ',ReceiptNumber,N' applied to ',@InvoiceNumber),300),ReceiptNumber,N'SalesReceipt',@ReturnId,N'Primary',@UserId FROM dbo.SalesReceipt WHERE Id=@ReturnId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesReceipt',CONVERT(NVARCHAR(120),@ReturnId),N'Allocate',(SELECT @SalesInvoiceId AS invoiceId,@InvoiceNumber AS invoiceNumber,@Amount AS amount,@NewBalance AS balance FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Receipt recorded and applied to invoice.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESINVOICE_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.SalesInvoice i JOIN dbo.DealerCustomer c ON c.Id=i.CustomerId JOIN dbo.FinishedProduct p ON p.Id=i.ProductId WHERE @SearchValue IS NULL OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),i.SalesOrderId) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT i.Id AS id,i.InvoiceNumber AS invoiceNumber,i.InvoiceDate AS invoiceDate,i.SalesOrderId AS salesOrderId,i.BranchId AS branchId,b.Name AS branchName,i.CustomerId AS customerId,c.BusinessName AS customerName,c.Code AS customerCode,i.ProductId AS productId,p.Code AS productCode,p.Name AS productName,p.Unit AS unit,i.Hsn AS hsn,i.Quantity AS quantity,i.Rate AS rate,i.DiscountPercent AS discountPercent,i.Subtotal AS subtotal,i.DiscountAmount AS discountAmount,i.TaxableValue AS taxableValue,i.GstPercent AS gstPercent,i.GstType AS gstType,i.SellerState AS sellerState,i.CustomerState AS customerState,i.CgstAmount AS cgstAmount,i.SgstAmount AS sgstAmount,i.IgstAmount AS igstAmount,i.TotalTax AS totalTax,i.InvoiceTotal AS invoiceTotal,i.PaidAmount AS paidAmount,i.BalanceAmount AS balanceAmount,i.PaymentStatus AS paymentStatus,i.BillingAddress AS billingAddress,i.ShippingAddress AS shippingAddress,posting.VoucherNumbers AS voucherNumbers FROM dbo.SalesInvoice i JOIN dbo.DealerCustomer c ON c.Id=i.CustomerId JOIN dbo.FinishedProduct p ON p.Id=i.ProductId JOIN dbo.CompanyBranch b ON b.Id=i.BranchId OUTER APPLY(SELECT STRING_AGG(v.VoucherNumber,N', ') AS VoucherNumbers FROM dbo.AccountingVoucher v WHERE v.SourceModule=N'SalesInvoice' AND v.SourceRecordId=i.Id) posting WHERE @SearchValue IS NULL OR i.InvoiceNumber LIKE N'%'+@SearchValue+N'%' OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),i.SalesOrderId) LIKE N'%'+@SearchValue+N'%' ORDER BY i.InvoiceDate DESC,i.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Sales invoices loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESINVOICE_INSERT
 @InvoiceDate DATE,@SalesOrderId BIGINT,@BranchId BIGINT,@Quantity DECIMAL(18,3),@ReceivableAccountId BIGINT,@SalesAccountId BIGINT,@TaxAccountId BIGINT,@BillingAddress NVARCHAR(300)=NULL,@ShippingAddress NVARCHAR(300)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 THROW 50631,N'Invoice quantity must be positive.',1;
  BEGIN TRANSACTION;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ReceivableAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50650,N'Select an active customer receivable asset account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@SalesAccountId AND AccountGroup=N'Income' AND Status=N'Active' AND IsDeleted=0) THROW 50651,N'Select an active sales income account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@TaxAccountId AND AccountGroup=N'Liabilities' AND Status=N'Active' AND IsDeleted=0) THROW 50652,N'Select an active GST output liability account.',1;
  DECLARE @CustomerId BIGINT,@ProductId BIGINT,@OrderDate DATE,@OrderQuantity DECIMAL(18,3),@Invoiced DECIMAL(18,3),@OrderStatus NVARCHAR(24),@Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),@GstPercent DECIMAL(5,2),@Hsn NVARCHAR(20),@SellerState NVARCHAR(80),@CustomerState NVARCHAR(80),@CustomerAddress NVARCHAR(300),@ShipAddress NVARCHAR(300),@Subtotal DECIMAL(18,2),@DiscountAmount DECIMAL(18,2),@Taxable DECIMAL(18,2),@TotalTax DECIMAL(18,2),@Cgst DECIMAL(18,2),@Sgst DECIMAL(18,2),@Igst DECIMAL(18,2),@InvoiceTotal DECIMAL(18,2),@CreditLimit DECIMAL(18,2),@OpeningBalance DECIMAL(18,2),@Outstanding DECIMAL(18,2),@GstType NVARCHAR(16);
  SELECT @CustomerId=o.CustomerId,@ProductId=o.ProductId,@OrderDate=o.OrderDate,@OrderQuantity=o.Quantity,@Invoiced=o.InvoicedQuantity,@OrderStatus=o.Status,@Rate=o.Rate,@DiscountPercent=o.DiscountPercent FROM dbo.SalesOrder o WITH(UPDLOCK,HOLDLOCK) WHERE o.Id=@SalesOrderId;
  IF @CustomerId IS NULL THROW 50632,N'Sales order was not found.',1;
  IF @OrderStatus<>N'Confirmed' THROW 50633,N'Only confirmed orders can be invoiced.',1;
  IF @InvoiceDate<@OrderDate THROW 50637,N'Invoice date cannot be before the sales order date.',1;
  IF @Quantity>@OrderQuantity-@Invoiced THROW 50634,N'Invoice quantity exceeds the uninvoiced order quantity.',1;
  SELECT @GstPercent=GstPercent,@Hsn=Hsn FROM dbo.FinishedProduct WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ProductId AND IsDeleted=0;
  SELECT @CustomerState=State,@CustomerAddress=Address,@CreditLimit=CreditLimit,@OpeningBalance=OpeningBalance FROM dbo.DealerCustomer WITH(UPDLOCK,HOLDLOCK) WHERE Id=@CustomerId AND IsDeleted=0 AND Status=N'Active';
  SELECT @SellerState=State FROM dbo.CompanyBranch WITH(UPDLOCK,HOLDLOCK) WHERE Id=@BranchId AND IsDeleted=0 AND Status=N'Active';
  IF @SellerState IS NULL OR @CustomerState IS NULL THROW 50635,N'Seller branch and customer state are required to calculate GST.',1;
  SET @ShipAddress=COALESCE(NULLIF(LTRIM(RTRIM(@ShippingAddress)),N''),@CustomerAddress);
  SET @BillingAddress=COALESCE(NULLIF(LTRIM(RTRIM(@BillingAddress)),N''),@CustomerAddress);
  SET @Subtotal=ROUND(@Quantity*@Rate,2);SET @DiscountAmount=ROUND(@Subtotal*@DiscountPercent/100,2);SET @Taxable=@Subtotal-@DiscountAmount;SET @TotalTax=ROUND(@Taxable*@GstPercent/100,2);
  IF UPPER(LTRIM(RTRIM(@SellerState)))=UPPER(LTRIM(RTRIM(@CustomerState))) BEGIN SET @GstType=N'Intra-State';SET @Cgst=ROUND(@TotalTax/2,2);SET @Sgst=@TotalTax-@Cgst;SET @Igst=0;END
  ELSE BEGIN SET @GstType=N'Inter-State';SET @Cgst=0;SET @Sgst=0;SET @Igst=@TotalTax;END
  SET @InvoiceTotal=@Taxable+@TotalTax;
  IF @CreditLimit>0
  BEGIN
   SELECT @Outstanding=COALESCE(SUM(BalanceAmount),0) FROM dbo.SalesInvoice WITH(UPDLOCK,HOLDLOCK) WHERE CustomerId=@CustomerId;
   IF @InvoiceTotal+CASE WHEN @OpeningBalance>0 THEN @OpeningBalance ELSE 0 END+@Outstanding>@CreditLimit THROW 50636,N'Invoice would exceed the customer credit limit.',1;
  END
  INSERT dbo.SalesInvoice(InvoiceDate,SalesOrderId,BranchId,CustomerId,ProductId,Quantity,Rate,DiscountPercent,GstPercent,Hsn,Subtotal,DiscountAmount,TaxableValue,SellerState,CustomerState,GstType,CgstAmount,SgstAmount,IgstAmount,TotalTax,InvoiceTotal,PaidAmount,BalanceAmount,PaymentStatus,BillingAddress,ShippingAddress,ReceivableAccountId,SalesAccountId,TaxAccountId,CreatedBy)
  VALUES(@InvoiceDate,@SalesOrderId,@BranchId,@CustomerId,@ProductId,@Quantity,@Rate,@DiscountPercent,@GstPercent,@Hsn,@Subtotal,@DiscountAmount,@Taxable,@SellerState,@CustomerState,@GstType,@Cgst,@Sgst,@Igst,@TotalTax,@InvoiceTotal,0,@InvoiceTotal,CASE WHEN @InvoiceTotal=0 THEN N'Paid' ELSE N'Unpaid' END,@BillingAddress,@ShipAddress,@ReceivableAccountId,@SalesAccountId,@TaxAccountId,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());UPDATE dbo.SalesOrder SET InvoicedQuantity=InvoicedQuantity+@Quantity WHERE Id=@SalesOrderId;
  IF @Taxable>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @InvoiceDate,N'Sales',@ReceivableAccountId,@SalesAccountId,@Taxable,CONCAT(N'Sales revenue · ',InvoiceNumber),InvoiceNumber,N'SalesInvoice',@ReturnId,N'Revenue',@UserId FROM dbo.SalesInvoice WHERE Id=@ReturnId;
  IF @TotalTax>0 INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @InvoiceDate,N'Sales',@ReceivableAccountId,@TaxAccountId,@TotalTax,CONCAT(N'GST output · ',InvoiceNumber),InvoiceNumber,N'SalesInvoice',@ReturnId,N'Tax',@UserId FROM dbo.SalesInvoice WHERE Id=@ReturnId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesInvoice',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @SalesOrderId AS salesOrderId,@Quantity AS quantity,@InvoiceTotal AS invoiceTotal,@TotalTax AS totalTax FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Sales invoice created.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESQUOTATION_INSERT
 @QuotationDate DATE,@CustomerId BIGINT,@ProductId BIGINT,@Quantity DECIMAL(18,3),@Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),@ValidUntil DATE,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 OR @Rate<0 OR @DiscountPercent NOT BETWEEN 0 AND 100 OR @ValidUntil<@QuotationDate THROW 50601,N'Quotation quantity, rate, discount or validity date is invalid.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer WHERE Id=@CustomerId AND IsDeleted=0 AND Status=N'Active') THROW 50602,N'Select an active customer.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0 AND Status=N'Active') THROW 50603,N'Select an active finished product.',1;
  BEGIN TRANSACTION;
  INSERT dbo.SalesQuotation(QuotationDate,CustomerId,ProductId,Quantity,Rate,DiscountPercent,ValidUntil,Remarks,CreatedBy) VALUES(@QuotationDate,@CustomerId,@ProductId,@Quantity,@Rate,@DiscountPercent,@ValidUntil,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesQuotation',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @CustomerId AS customerId,@ProductId AS productId,@Quantity AS quantity,@Rate AS rate,@DiscountPercent AS discountPercent FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Sales quotation created.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESQUOTATION_STATUS
 @Id BIGINT,@Status NVARCHAR(12),@UserId BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Status NOT IN(N'Accepted',N'Rejected',N'Expired') THROW 50604,N'Quotation status transition is invalid.',1;
  BEGIN TRANSACTION;
  DECLARE @Current NVARCHAR(12),@ValidUntil DATE;SELECT @Current=Status,@ValidUntil=ValidUntil FROM dbo.SalesQuotation WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id;
  IF @Current IS NULL THROW 50605,N'Sales quotation was not found.',1;
  IF @Current<>N'Open' THROW 50606,N'Only an open quotation can change status.',1;
  IF @Status=N'Accepted' AND @ValidUntil<CONVERT(DATE,GETDATE()) THROW 50607,N'An expired quotation cannot be accepted.',1;
  IF @Status=N'Expired' AND @ValidUntil>=CONVERT(DATE,GETDATE()) THROW 50608,N'This quotation has not expired yet.',1;
  UPDATE dbo.SalesQuotation SET Status=@Status WHERE Id=@Id;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesQuotation',CONVERT(NVARCHAR(120),@Id),N'StatusChange',(SELECT @Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Sales quotation status updated.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESORDER_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.SalesOrder o JOIN dbo.DealerCustomer c ON c.Id=o.CustomerId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId WHERE @SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT o.Id AS id,o.OrderDate AS orderDate,o.CustomerId AS customerId,c.Code AS customerCode,c.BusinessName AS customerName,o.ProductId AS productId,p.Code AS productCode,p.Name AS productName,o.QuoteId AS quoteId,o.Quantity AS quantity,o.Rate AS rate,o.DiscountPercent AS discountPercent,CONVERT(DECIMAL(18,2),o.Quantity*o.Rate*(1-o.DiscountPercent/100)) AS lineTotal,o.DeliveryDate AS deliveryDate,o.InvoicedQuantity AS invoicedQuantity,o.DispatchedQuantity AS dispatchedQuantity,o.Quantity-o.InvoicedQuantity AS pendingInvoiceQuantity,o.Quantity-o.DispatchedQuantity AS pendingDispatchQuantity,COALESCE(s.AvailableQuantity,0) AS availableQuantity,CASE WHEN COALESCE(s.AvailableQuantity,0)>=o.Quantity THEN o.Quantity ELSE COALESCE(s.AvailableQuantity,0) END AS stockCheckQuantity,o.Status AS status,o.Remarks AS remarks FROM dbo.SalesOrder o JOIN dbo.DealerCustomer c ON c.Id=o.CustomerId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId LEFT JOIN dbo.vw_FinishedGoodsStock s ON s.ProductId=o.ProductId WHERE @SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%' ORDER BY o.OrderDate DESC,o.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Sales orders loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESORDER_INSERT
 @OrderDate DATE,@CustomerId BIGINT,@ProductId BIGINT,@Quantity DECIMAL(18,3),@Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),@DeliveryDate DATE,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 OR @Rate<0 OR @DiscountPercent NOT BETWEEN 0 AND 100 OR @DeliveryDate<@OrderDate THROW 50611,N'Sales order quantity, rate, discount or delivery date is invalid.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer WHERE Id=@CustomerId AND IsDeleted=0 AND Status=N'Active') THROW 50612,N'Select an active customer.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0 AND Status=N'Active') THROW 50613,N'Select an active finished product.',1;
  BEGIN TRANSACTION;
  INSERT dbo.SalesOrder(OrderDate,CustomerId,ProductId,Quantity,Rate,DiscountPercent,DeliveryDate,Remarks,CreatedBy) VALUES(@OrderDate,@CustomerId,@ProductId,@Quantity,@Rate,@DiscountPercent,@DeliveryDate,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesOrder',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @CustomerId AS customerId,@ProductId AS productId,@Quantity AS quantity FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Sales order created pending confirmation.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESORDER_FROM_QUOTE
 @QuoteId BIGINT,@DeliveryDate DATE,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @QuoteStatus NVARCHAR(12),@ValidUntil DATE,@QuotationDate DATE,@CustomerId BIGINT,@ProductId BIGINT,@Quantity DECIMAL(18,3),@Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),@Today DATE=CONVERT(DATE,GETDATE());
  SELECT @QuoteStatus=Status,@ValidUntil=ValidUntil,@QuotationDate=QuotationDate,@CustomerId=CustomerId,@ProductId=ProductId,@Quantity=Quantity,@Rate=Rate,@DiscountPercent=DiscountPercent FROM dbo.SalesQuotation WITH(UPDLOCK,HOLDLOCK) WHERE Id=@QuoteId;
  IF @QuoteStatus IS NULL THROW 50614,N'Sales quotation was not found.',1;
  IF @QuoteStatus<>N'Accepted' OR @ValidUntil<@Today THROW 50615,N'Only a valid accepted quotation can convert to a sales order.',1;
  IF @DeliveryDate<@Today THROW 50623,N'Delivery date cannot be before today.',1;
  INSERT dbo.SalesOrder(OrderDate,CustomerId,ProductId,QuoteId,Quantity,Rate,DiscountPercent,DeliveryDate,CreatedBy) VALUES(@Today,@CustomerId,@ProductId,@QuoteId,@Quantity,@Rate,@DiscountPercent,@DeliveryDate,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());UPDATE dbo.SalesQuotation SET Status=N'Converted' WHERE Id=@QuoteId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesOrder',CONVERT(NVARCHAR(120),@ReturnId),N'ConvertQuotation',(SELECT @QuoteId AS quotationId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Quotation converted to a pending sales order.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_SALESORDER_STATUS
 @Id BIGINT,@Status NVARCHAR(24),@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Status NOT IN(N'Confirmed',N'Cancelled') THROW 50616,N'Sales order status transition is invalid.',1;
  BEGIN TRANSACTION;
  DECLARE @ProductId BIGINT,@Quantity DECIMAL(18,3),@OrderDate DATE,@Current NVARCHAR(24),@Invoiced DECIMAL(18,3),@Dispatched DECIMAL(18,3),@MovementId BIGINT,@MovementMessage NVARCHAR(4000),@MovementOk BIT,@Reference NVARCHAR(120),@Today DATE=CONVERT(DATE,GETDATE());
  SELECT @ProductId=ProductId,@Quantity=Quantity,@OrderDate=OrderDate,@Current=Status,@Invoiced=InvoicedQuantity,@Dispatched=DispatchedQuantity FROM dbo.SalesOrder WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id;
  IF @ProductId IS NULL THROW 50617,N'Sales order was not found.',1;
  IF @Status=N'Confirmed'
  BEGIN
   IF @Current<>N'Pending Confirmation' THROW 50618,N'Only pending sales orders can be confirmed.',1;
   SET @MovementMessage=NULL;SET @MovementOk=0;SET @Reference=N'SO-'+CONVERT(NVARCHAR(30),@Id);
   EXEC dbo.USP_FINISHEDGOODSMOVEMENT_INSERT @ProductId=@ProductId,@MovementDate=@Today,@MovementType=N'Reserve',@Quantity=@Quantity,@Condition=N'NA',@Reference=@Reference,@Remarks=N'Sales order reservation',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementOk OUTPUT;
   IF @MovementOk=0 THROW 50619,@MovementMessage,1;
  END
  ELSE
  BEGIN
   IF @Current NOT IN(N'Pending Confirmation',N'Confirmed') THROW 50620,N'Only uncompleted sales orders can be cancelled.',1;
   IF @Invoiced>0 OR @Dispatched>0 THROW 50621,N'An invoiced or dispatched order cannot be cancelled.',1;
   IF @Current=N'Confirmed'
   BEGIN
    SET @MovementMessage=NULL;SET @MovementOk=0;SET @Reference=N'SO-'+CONVERT(NVARCHAR(30),@Id);
    EXEC dbo.USP_FINISHEDGOODSMOVEMENT_INSERT @ProductId=@ProductId,@MovementDate=@Today,@MovementType=N'Release Reservation',@Quantity=@Quantity,@Condition=N'NA',@Reference=@Reference,@Remarks=N'Sales order cancellation',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementOk OUTPUT;
    IF @MovementOk=0 THROW 50622,@MovementMessage,1;
   END
  END
  UPDATE dbo.SalesOrder SET Status=@Status WHERE Id=@Id;SET @ReturnId=@Id;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'SalesOrder',CONVERT(NVARCHAR(120),@Id),N'StatusChange',(SELECT @Current AS previousStatus,@Status AS status,@MovementId AS stockMovementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=CASE WHEN @Status=N'Confirmed' THEN N'Sales order confirmed and stock reserved.' ELSE N'Sales order cancelled.' END;SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
