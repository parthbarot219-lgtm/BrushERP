CREATE OR ALTER PROCEDURE dbo.USP_POSSALE_INSERT
    @InvoiceDate DATE,@BranchId BIGINT,@CustomerId BIGINT,@ProductId BIGINT,@Quantity DECIMAL(18,3),
    @Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),@Barcode NVARCHAR(80)=NULL,
    @PaymentMode NVARCHAR(20)=N'Cash',@PaidAmount DECIMAL(18,2)=0,@PaymentAccountId BIGINT=NULL,
    @ReceivableAccountId BIGINT,@SalesAccountId BIGINT,@TaxAccountId BIGINT,
    @Reference NVARCHAR(120)=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF @Quantity<=0 OR @Rate<0 OR @DiscountPercent<0 OR @DiscountPercent>100 THROW 50941,N'POS quantity, rate or discount is invalid.',1;
        IF @PaidAmount<0 THROW 50942,N'Paid amount cannot be negative.',1;
        IF @PaidAmount>0 AND @PaymentAccountId IS NULL THROW 50943,N'A payment account is required for a paid POS sale.',1;
        IF @PaymentMode NOT IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque') THROW 50944,N'Select a supported payment mode.',1;
        BEGIN TRANSACTION;

        DECLARE @ProductBarcode NVARCHAR(80),@GstPercent DECIMAL(5,2),@Hsn NVARCHAR(20),
            @CustomerState NVARCHAR(80),@CustomerAddress NVARCHAR(300),@CustomerName NVARCHAR(160),
            @SellerState NVARCHAR(80),@Subtotal DECIMAL(18,2),@Discount DECIMAL(18,2),
            @Taxable DECIMAL(18,2),@Tax DECIMAL(18,2),@Cgst DECIMAL(18,2)=0,@Sgst DECIMAL(18,2)=0,@Igst DECIMAL(18,2)=0,
            @InvoiceTotal DECIMAL(18,2),@GstType NVARCHAR(16),@OrderId BIGINT,            @InvoiceId BIGINT,@OpeningStock DECIMAL(18,3),@OnHand DECIMAL(18,3),@Reserved DECIMAL(18,3),
            @Available DECIMAL(18,3),@OutwardId BIGINT,@ReceiptId BIGINT,@InvoiceNumber NVARCHAR(40),@Balance DECIMAL(18,2);

        IF NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer WHERE Id=@CustomerId AND IsDeleted=0 AND Status=N'Active') THROW 50945,N'Select an active customer.',1;
        SELECT @ProductBarcode=Barcode,@GstPercent=GstPercent,@Hsn=Hsn,@OpeningStock=OpeningStock
        FROM dbo.FinishedProduct WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ProductId AND IsDeleted=0 AND Status=N'Active';
        IF @GstPercent IS NULL THROW 50946,N'Select an active finished product.',1;
        IF NULLIF(LTRIM(RTRIM(@Barcode)),N'') IS NOT NULL AND @ProductBarcode IS NOT NULL AND @Barcode<>@ProductBarcode
            THROW 50947,N'Barcode does not match the selected finished product.',1;
        SELECT @SellerState=State FROM dbo.CompanyBranch WITH(UPDLOCK,HOLDLOCK) WHERE Id=@BranchId AND IsDeleted=0 AND Status=N'Active';
        SELECT @CustomerState=State,@CustomerAddress=Address,@CustomerName=BusinessName
        FROM dbo.DealerCustomer WITH(UPDLOCK,HOLDLOCK) WHERE Id=@CustomerId AND IsDeleted=0 AND Status=N'Active';
        IF @SellerState IS NULL OR @CustomerState IS NULL THROW 50948,N'Seller branch and customer state are required to calculate GST.',1;

        IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WHERE Id=@ReceivableAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50949,N'Select an active receivable account.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WHERE Id=@SalesAccountId AND AccountGroup=N'Income' AND Status=N'Active' AND IsDeleted=0) THROW 50950,N'Select an active sales account.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WHERE Id=@TaxAccountId AND AccountGroup=N'Liabilities' AND Status=N'Active' AND IsDeleted=0) THROW 50951,N'Select an active GST output account.',1;
        IF @PaidAmount>0 AND NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WHERE Id=@PaymentAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50952,N'Select an active cash or bank account.',1;

        SET @Subtotal=ROUND(@Quantity*@Rate,2);
        SET @Discount=ROUND(@Subtotal*@DiscountPercent/100.0,2);
        SET @Taxable=@Subtotal-@Discount;
        SET @Tax=ROUND(@Taxable*@GstPercent/100.0,2);
        IF UPPER(LTRIM(RTRIM(@SellerState)))=UPPER(LTRIM(RTRIM(@CustomerState)))
        BEGIN SET @GstType=N'Intra-State';SET @Cgst=ROUND(@Tax/2.0,2);SET @Sgst=@Tax-@Cgst;END
        ELSE BEGIN SET @GstType=N'Inter-State';SET @Igst=@Tax;END
        SET @InvoiceTotal=@Taxable+@Tax;
        IF @PaidAmount>@InvoiceTotal THROW 50953,N'Paid amount cannot exceed the POS invoice total.',1;

        INSERT dbo.SalesOrder(OrderDate,CustomerId,ProductId,Quantity,Rate,DiscountPercent,DeliveryDate,InvoicedQuantity,DispatchedQuantity,Status,Remarks,CreatedBy)
        VALUES(@InvoiceDate,@CustomerId,@ProductId,@Quantity,@Rate,@DiscountPercent,@InvoiceDate,@Quantity,@Quantity,N'Completed',CONCAT(N'POS counter sale · ',COALESCE(NULLIF(LTRIM(RTRIM(@Remarks)),N''),@CustomerName)),@UserId);
        SET @OrderId=CONVERT(BIGINT,SCOPE_IDENTITY());

        SET @Balance=CASE WHEN @InvoiceTotal-@PaidAmount>0 THEN @InvoiceTotal-@PaidAmount ELSE 0 END;
        INSERT dbo.SalesInvoice(InvoiceDate,SalesOrderId,BranchId,CustomerId,ProductId,Quantity,Rate,DiscountPercent,GstPercent,Hsn,
            Subtotal,DiscountAmount,TaxableValue,SellerState,CustomerState,GstType,CgstAmount,SgstAmount,IgstAmount,TotalTax,InvoiceTotal,
            PaidAmount,BalanceAmount,PaymentStatus,BillingAddress,ShippingAddress,ReceivableAccountId,SalesAccountId,TaxAccountId,CreatedBy)
        VALUES(@InvoiceDate,@OrderId,@BranchId,@CustomerId,@ProductId,@Quantity,@Rate,@DiscountPercent,@GstPercent,@Hsn,
            @Subtotal,@Discount,@Taxable,@SellerState,@CustomerState,@GstType,@Cgst,@Sgst,@Igst,@Tax,@InvoiceTotal,
            @PaidAmount,@Balance,CASE WHEN @Balance=0 THEN N'Paid' ELSE N'Partial' END,@CustomerAddress,@CustomerAddress,
            @ReceivableAccountId,@SalesAccountId,@TaxAccountId,@UserId);
        SET @InvoiceId=CONVERT(BIGINT,SCOPE_IDENTITY());
        SELECT @InvoiceNumber=InvoiceNumber FROM dbo.SalesInvoice WHERE Id=@InvoiceId;

        SELECT @OnHand=@OpeningStock+COALESCE(SUM(CASE
            WHEN MovementType IN(N'Adjust +',N'Production Inward') THEN Quantity
            WHEN MovementType IN(N'Adjust -',N'Outward',N'Damaged') THEN -Quantity
            WHEN MovementType=N'Sales Return' AND Condition=N'Good' THEN Quantity ELSE 0 END),0),
            @Reserved=COALESCE(SUM(CASE WHEN MovementType=N'Reserve' THEN Quantity WHEN MovementType=N'Release Reservation' THEN -Quantity ELSE 0 END),0)
        FROM dbo.FinishedGoodsMovement WITH(UPDLOCK,HOLDLOCK) WHERE ProductId=@ProductId;
        SET @Available=@OnHand-@Reserved;
        IF @Quantity>@Available THROW 50954,N'POS quantity exceeds available finished-goods stock.',1;
        INSERT dbo.FinishedGoodsMovement(ProductId,MovementDate,MovementType,Quantity,Condition,Reference,Barcode,Remarks,CreatedBy)
        VALUES(@ProductId,@InvoiceDate,N'Outward',@Quantity,N'NA',CONCAT(N'POS-',CONVERT(NVARCHAR(30),@InvoiceId)),
            COALESCE(NULLIF(LTRIM(RTRIM(@Barcode)),N''),@ProductBarcode),N'POS counter-sale outward',@UserId);
        SET @OutwardId=CONVERT(BIGINT,SCOPE_IDENTITY());

        IF @Taxable>0
            INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy)
            VALUES(@InvoiceDate,N'Sales',@ReceivableAccountId,@SalesAccountId,@Taxable,CONCAT(N'POS sales revenue · ',@InvoiceNumber),@InvoiceNumber,N'PosSale',@InvoiceId,N'Revenue',@UserId);
        IF @Tax>0
            INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy)
            VALUES(@InvoiceDate,N'Sales',@ReceivableAccountId,@TaxAccountId,@Tax,CONCAT(N'POS GST output · ',@InvoiceNumber),@InvoiceNumber,N'PosSale',@InvoiceId,N'Tax',@UserId);

        IF @PaidAmount>0
        BEGIN
            INSERT dbo.SalesReceipt(ReceiptDate,CustomerId,PaymentMode,Amount,PaymentAccountId,ReceivableAccountId,Reference,Remarks,CreatedBy)
            VALUES(@InvoiceDate,@CustomerId,@PaymentMode,@PaidAmount,@PaymentAccountId,@ReceivableAccountId,NULLIF(LTRIM(RTRIM(@Reference)),N''),N'Paid at POS',@UserId);
            SET @ReceiptId=CONVERT(BIGINT,SCOPE_IDENTITY());
            INSERT dbo.SalesReceiptAllocation(SalesReceiptId,SalesInvoiceId,Amount) VALUES(@ReceiptId,@InvoiceId,@PaidAmount);
            INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy)
            SELECT @InvoiceDate,N'Receipt',@PaymentAccountId,@ReceivableAccountId,@PaidAmount,
                CONCAT(N'POS receipt · ',ReceiptNumber),ReceiptNumber,N'SalesReceipt',@ReceiptId,N'Primary',@UserId
            FROM dbo.SalesReceipt WHERE Id=@ReceiptId;
        END;

        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'POS',CONVERT(NVARCHAR(120),@InvoiceId),N'Create',
            (SELECT @InvoiceId AS invoiceId,@OrderId AS orderId,@ProductId AS productId,@Quantity AS quantity,@InvoiceTotal AS invoiceTotal,@PaidAmount AS paidAmount,@OutwardId AS outwardMovementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));

        SET @ReturnId=@InvoiceId;
        COMMIT TRANSACTION;
        SET @Message=N'POS sale posted successfully.';
        SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
