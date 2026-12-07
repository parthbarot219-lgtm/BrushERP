/* BrushERP Phase 1 additive migration */

IF COL_LENGTH(N'dbo.AccountingVoucher',N'IsReversed') IS NULL
    ALTER TABLE dbo.AccountingVoucher ADD IsReversed BIT NOT NULL CONSTRAINT DF_AccountingVoucher_IsReversed DEFAULT(0);
GO
IF COL_LENGTH(N'dbo.AccountingVoucher',N'ReversalVoucherId') IS NULL
    ALTER TABLE dbo.AccountingVoucher ADD ReversalVoucherId BIGINT NULL;
GO
IF COL_LENGTH(N'dbo.AccountingVoucher',N'OriginalVoucherId') IS NULL
    ALTER TABLE dbo.AccountingVoucher ADD OriginalVoucherId BIGINT NULL;
GO

IF OBJECT_ID(N'dbo.BarcodeScanLog',N'U') IS NULL
CREATE TABLE dbo.BarcodeScanLog
(
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BarcodeScanLog PRIMARY KEY,
    ScanDate DATE NOT NULL CONSTRAINT DF_BarcodeScanLog_ScanDate DEFAULT(CAST(SYSUTCDATETIME() AS date)),
    ProductId BIGINT NULL,
    Barcode NVARCHAR(80) NOT NULL,
    Action NVARCHAR(30) NOT NULL,
    Quantity DECIMAL(18,3) NOT NULL CONSTRAINT DF_BarcodeScanLog_Quantity DEFAULT(0),
    Reference NVARCHAR(120) NULL,
    UserId BIGINT NULL,
    CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_BarcodeScanLog_CreatedAt DEFAULT(SYSUTCDATETIME())
);
GO

IF OBJECT_ID(N'dbo.BarcodeRegister',N'U') IS NULL
CREATE TABLE dbo.BarcodeRegister
(
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BarcodeRegister PRIMARY KEY,
    Kind NVARCHAR(30) NOT NULL,
    Item NVARCHAR(160) NOT NULL,
    Barcode NVARCHAR(80) NOT NULL,
    Remarks NVARCHAR(500) NULL,
    CreatedBy BIGINT NULL,
    CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_BarcodeRegister_CreatedAt DEFAULT(SYSUTCDATETIME())
);
GO

IF OBJECT_ID(N'dbo.GstRegistration',N'U') IS NULL
CREATE TABLE dbo.GstRegistration
(
    Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_GstRegistration PRIMARY KEY,
    Gstin NVARCHAR(30) NOT NULL,
    LegalName NVARCHAR(160) NOT NULL,
    TradeName NVARCHAR(160) NULL,
    State NVARCHAR(80) NOT NULL,
    RegistrationType NVARCHAR(20) NOT NULL,
    RegistrationDate DATE NOT NULL,
    FilingFrequency NVARCHAR(20) NOT NULL,
    Address NVARCHAR(500) NULL,
    Status NVARCHAR(12) NOT NULL,
    CreatedBy BIGINT NULL,
    CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_GstRegistration_CreatedAt DEFAULT(SYSUTCDATETIME())
);
GO

IF OBJECT_ID(N'dbo.GstRate',N'U') IS NULL
CREATE TABLE dbo.GstRate(Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_GstRate PRIMARY KEY,Rate DECIMAL(5,2) NOT NULL,Description NVARCHAR(160) NOT NULL,Status NVARCHAR(12) NOT NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_GstRate_CreatedAt DEFAULT(SYSUTCDATETIME()));
GO
IF OBJECT_ID(N'dbo.HsnMaster',N'U') IS NULL
CREATE TABLE dbo.HsnMaster(Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HsnMaster PRIMARY KEY,Hsn NVARCHAR(20) NOT NULL,Description NVARCHAR(160) NOT NULL,GstRate DECIMAL(5,2) NOT NULL,Uqc NVARCHAR(20) NOT NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_HsnMaster_CreatedAt DEFAULT(SYSUTCDATETIME()));
GO
IF OBJECT_ID(N'dbo.OtherGstEntry',N'U') IS NULL
CREATE TABLE dbo.OtherGstEntry(Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_OtherGstEntry PRIMARY KEY,EntryDate DATE NOT NULL,EntryType NVARCHAR(10) NOT NULL,Party NVARCHAR(160) NULL,Gstin NVARCHAR(30) NULL,Taxable DECIMAL(18,2) NOT NULL,GstPct DECIMAL(5,2) NOT NULL,TaxType NVARCHAR(20) NOT NULL,Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_OtherGstEntry_CreatedAt DEFAULT(SYSUTCDATETIME()));
GO

/* Include Other GST entries in GST report totals and records. */
CREATE OR ALTER PROCEDURE dbo.USP_GST_REPORT
 @ReportType NVARCHAR(10)=N'All',@FromDate DATE=NULL,@ToDate DATE=NULL,@SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 CREATE TABLE #GSTRows(ReportType NVARCHAR(6),DocumentType NVARCHAR(30),DocumentNumber NVARCHAR(100),TransactionDate DATE,PartyName NVARCHAR(160),GstRate DECIMAL(5,2),TaxableAmount DECIMAL(18,2),TaxAmount DECIMAL(18,2),CgstAmount DECIMAL(18,2),SgstAmount DECIMAL(18,2),IgstAmount DECIMAL(18,2),TaxSplitAvailable BIT,SourceOrder INT,SourceId BIGINT);
 INSERT #GSTRows
 SELECT N'Input',N'Purchase Invoice',i.InvoiceNumber,i.InvoiceDate,s.Name,i.GstPercent,i.TaxableAmount,i.TaxAmount,NULL,NULL,NULL,0,10,i.Id FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder o ON o.Id=i.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=o.SupplierId;
 INSERT #GSTRows
 SELECT N'Input',N'Purchase Return',CONCAT(N'PR-',r.Id),r.ReturnDate,s.Name,r.GstPercent,-r.TaxableAmount,-r.TaxAmount,NULL,NULL,NULL,0,20,r.Id FROM dbo.PurchaseReturn r JOIN dbo.PurchaseOrder o ON o.Id=r.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=o.SupplierId;
 INSERT #GSTRows
 SELECT N'Output',N'Sales Invoice',i.InvoiceNumber,i.InvoiceDate,c.BusinessName,i.GstPercent,i.TaxableValue,i.TotalTax,i.CgstAmount,i.SgstAmount,i.IgstAmount,1,30,i.Id FROM dbo.SalesInvoice i JOIN dbo.DealerCustomer c ON c.Id=i.CustomerId;
 INSERT #GSTRows
 SELECT N'Output',N'Sales Return',r.CreditNoteNumber,r.ReturnDate,c.BusinessName,i.GstPercent,-r.TaxableValue,-(r.CgstAmount+r.SgstAmount+r.IgstAmount),-r.CgstAmount,-r.SgstAmount,-r.IgstAmount,1,40,r.Id FROM dbo.SalesReturn r JOIN dbo.DealerCustomer c ON c.Id=r.CustomerId JOIN dbo.SalesInvoice i ON i.Id=r.SalesInvoiceId;
 IF OBJECT_ID(N'dbo.OtherGstEntry',N'U') IS NOT NULL
 INSERT #GSTRows
 SELECT CASE EntryType WHEN N'Input' THEN N'Input' ELSE N'Output' END,N'Other GST Entry',CONCAT(N'OGE-',Id),EntryDate,COALESCE(Party,N'Other'),GstPct,Taxable,ROUND(Taxable*GstPct/100,2),
 CASE WHEN TaxType=N'CGST+SGST' THEN ROUND(Taxable*GstPct/200,2) ELSE NULL END,
 CASE WHEN TaxType=N'CGST+SGST' THEN ROUND(Taxable*GstPct/200,2) ELSE NULL END,
 CASE WHEN TaxType=N'IGST' THEN ROUND(Taxable*GstPct/100,2) ELSE NULL END,
 1,50,Id
 FROM dbo.OtherGstEntry;
 SELECT @TotalRecord=COUNT_BIG(1) FROM #GSTRows WHERE (@ReportType=N'All' OR ReportType=@ReportType) AND (@FromDate IS NULL OR TransactionDate>=@FromDate) AND (@ToDate IS NULL OR TransactionDate<=@ToDate);
 DECLARE @InputTax DECIMAL(18,2),@OutputTax DECIMAL(18,2),@InputTaxable DECIMAL(18,2),@OutputTaxable DECIMAL(18,2);
 SELECT @InputTax=SUM(CASE WHEN ReportType=N'Input' THEN TaxAmount ELSE 0 END),@OutputTax=SUM(CASE WHEN ReportType=N'Output' THEN TaxAmount ELSE 0 END),@InputTaxable=SUM(CASE WHEN ReportType=N'Input' THEN TaxableAmount ELSE 0 END),@OutputTaxable=SUM(CASE WHEN ReportType=N'Output' THEN TaxableAmount ELSE 0 END) FROM #GSTRows;
 SELECT @ResultJson=(SELECT JSON_QUERY((SELECT ReportType AS reportType,DocumentType AS documentType,DocumentNumber AS documentNumber,TransactionDate AS transactionDate,PartyName AS partyName,GstRate AS gstRate,TaxableAmount AS taxableAmount,TaxAmount AS taxAmount,CgstAmount AS cgstAmount,SgstAmount AS sgstAmount,IgstAmount AS igstAmount,TaxSplitAvailable AS taxSplitAvailable FROM #GSTRows WHERE (@ReportType=N'All' OR ReportType=@ReportType) AND (@FromDate IS NULL OR TransactionDate>=@FromDate) AND (@ToDate IS NULL OR TransactionDate<=@ToDate) ORDER BY TransactionDate DESC,SourceOrder,SourceId OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH)) AS records,JSON_QUERY((SELECT COALESCE(@InputTax,0) AS inputTax,COALESCE(@OutputTax,0) AS outputTax,COALESCE(@OutputTax,0)-COALESCE(@InputTax,0) AS netTax,COALESCE(@InputTaxable,0) AS inputTaxable,COALESCE(@OutputTaxable,0) AS outputTaxable FOR JSON PATH,WITHOUT_ARRAY_WRAPPER)) AS totals FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 SET @ResultJson=COALESCE(@ResultJson,N'{"records":[],"totals":{}}');SET @Message=N'GST transaction report loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ACCOUNTINGVOUCHER_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
 SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.AccountingVoucher;
 SET @ResultJson=(SELECT v.Id AS id,v.VoucherNumber AS voucherNumber,v.VoucherDate AS voucherDate,v.VoucherType AS voucherType,v.DebitAccountId AS debitAccountId,da.Code AS debitAccountCode,da.Name AS debitAccountName,v.CreditAccountId AS creditAccountId,ca.Code AS creditAccountCode,ca.Name AS creditAccountName,v.Amount AS amount,v.PartyType AS partyType,COALESCE(v.CustomerId,v.SupplierId) AS partyId,COALESCE(c.BusinessName,s.Name) AS partyName,v.PartySide AS partySide,v.Narration AS narration,v.Reference AS reference,v.SourceComponent AS sourceComponent,v.IsReversed AS isReversed,v.ReversalVoucherId AS reversalVoucherId,v.OriginalVoucherId AS originalVoucherId
 FROM dbo.AccountingVoucher v JOIN dbo.ChartOfAccount da ON da.Id=v.DebitAccountId JOIN dbo.ChartOfAccount ca ON ca.Id=v.CreditAccountId LEFT JOIN dbo.DealerCustomer c ON c.Id=v.CustomerId LEFT JOIN dbo.Supplier s ON s.Id=v.SupplierId
 WHERE @SearchValue IS NULL OR v.VoucherNumber LIKE N'%'+@SearchValue+N'%' OR v.Narration LIKE N'%'+@SearchValue+N'%' OR v.Reference LIKE N'%'+@SearchValue+N'%'
 ORDER BY v.VoucherDate DESC,v.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Accounting vouchers loaded.';SET @IsSucceeded=1;
END;
GO
