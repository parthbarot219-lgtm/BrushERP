CREATE OR ALTER PROCEDURE dbo.USP_GST_REPORT
 @ReportType NVARCHAR(10)=N'All',@FromDate DATE=NULL,@ToDate DATE=NULL,@SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 BEGIN TRY
  IF @ReportType NOT IN(N'All',N'Input',N'Output') THROW 50861,N'Report type must be All, Input, or Output.',1;
  IF @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND @FromDate>@ToDate THROW 50862,N'From date cannot be after to date.',1;
  CREATE TABLE #GSTRows(ReportType NVARCHAR(6) NOT NULL,DocumentType NVARCHAR(30) NOT NULL,DocumentNumber NVARCHAR(100) NOT NULL,TransactionDate DATE NOT NULL,PartyName NVARCHAR(160) NOT NULL,GstRate DECIMAL(5,2) NOT NULL,TaxableAmount DECIMAL(18,2) NOT NULL,TaxAmount DECIMAL(18,2) NOT NULL,CgstAmount DECIMAL(18,2) NULL,SgstAmount DECIMAL(18,2) NULL,IgstAmount DECIMAL(18,2) NULL,TaxSplitAvailable BIT NOT NULL,SourceOrder INT NOT NULL,SourceId BIGINT NOT NULL);
  INSERT #GSTRows
  SELECT N'Input',N'Purchase Invoice',i.InvoiceNumber,i.InvoiceDate,s.Name,i.GstPercent,i.TaxableAmount,i.TaxAmount,NULL,NULL,NULL,0,10,i.Id FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder o ON o.Id=i.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=o.SupplierId;
  INSERT #GSTRows
  SELECT N'Input',N'Purchase Return',CONCAT(N'PR-',r.Id),r.ReturnDate,s.Name,r.GstPercent,-r.TaxableAmount,-r.TaxAmount,NULL,NULL,NULL,0,20,r.Id FROM dbo.PurchaseReturn r JOIN dbo.PurchaseOrder o ON o.Id=r.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=o.SupplierId;
  INSERT #GSTRows
  SELECT N'Output',N'Sales Invoice',i.InvoiceNumber,i.InvoiceDate,c.BusinessName,i.GstPercent,i.TaxableValue,i.TotalTax,i.CgstAmount,i.SgstAmount,i.IgstAmount,1,30,i.Id FROM dbo.SalesInvoice i JOIN dbo.DealerCustomer c ON c.Id=i.CustomerId;
  INSERT #GSTRows
  SELECT N'Output',N'Sales Return',r.CreditNoteNumber,r.ReturnDate,c.BusinessName,i.GstPercent,-r.TaxableValue,-(r.CgstAmount+r.SgstAmount+r.IgstAmount),-r.CgstAmount,-r.SgstAmount,-r.IgstAmount,1,40,r.Id FROM dbo.SalesReturn r JOIN dbo.DealerCustomer c ON c.Id=r.CustomerId JOIN dbo.SalesInvoice i ON i.Id=r.SalesInvoiceId;
  SELECT @TotalRecord=COUNT_BIG(1) FROM #GSTRows WHERE (@ReportType=N'All' OR ReportType=@ReportType) AND (@FromDate IS NULL OR TransactionDate>=@FromDate) AND (@ToDate IS NULL OR TransactionDate<=@ToDate) AND (@SearchValue IS NULL OR DocumentNumber LIKE N'%'+@SearchValue+N'%' OR PartyName LIKE N'%'+@SearchValue+N'%' OR DocumentType LIKE N'%'+@SearchValue+N'%');
  DECLARE @InputTax DECIMAL(18,2),@OutputTax DECIMAL(18,2),@InputTaxable DECIMAL(18,2),@OutputTaxable DECIMAL(18,2);
  SELECT @InputTax=COALESCE(SUM(CASE WHEN ReportType=N'Input' THEN TaxAmount ELSE 0 END),0),@OutputTax=COALESCE(SUM(CASE WHEN ReportType=N'Output' THEN TaxAmount ELSE 0 END),0),@InputTaxable=COALESCE(SUM(CASE WHEN ReportType=N'Input' THEN TaxableAmount ELSE 0 END),0),@OutputTaxable=COALESCE(SUM(CASE WHEN ReportType=N'Output' THEN TaxableAmount ELSE 0 END),0) FROM #GSTRows WHERE (@ReportType=N'All' OR ReportType=@ReportType) AND (@FromDate IS NULL OR TransactionDate>=@FromDate) AND (@ToDate IS NULL OR TransactionDate<=@ToDate) AND (@SearchValue IS NULL OR DocumentNumber LIKE N'%'+@SearchValue+N'%' OR PartyName LIKE N'%'+@SearchValue+N'%' OR DocumentType LIKE N'%'+@SearchValue+N'%');
  SELECT @ResultJson=(SELECT JSON_QUERY((SELECT ReportType AS reportType,DocumentType AS documentType,DocumentNumber AS documentNumber,TransactionDate AS transactionDate,PartyName AS partyName,GstRate AS gstRate,TaxableAmount AS taxableAmount,TaxAmount AS taxAmount,CgstAmount AS cgstAmount,SgstAmount AS sgstAmount,IgstAmount AS igstAmount,TaxSplitAvailable AS taxSplitAvailable FROM #GSTRows WHERE (@ReportType=N'All' OR ReportType=@ReportType) AND (@FromDate IS NULL OR TransactionDate>=@FromDate) AND (@ToDate IS NULL OR TransactionDate<=@ToDate) AND (@SearchValue IS NULL OR DocumentNumber LIKE N'%'+@SearchValue+N'%' OR PartyName LIKE N'%'+@SearchValue+N'%' OR DocumentType LIKE N'%'+@SearchValue+N'%') ORDER BY TransactionDate,SourceOrder,SourceId OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH)) AS records,JSON_QUERY((SELECT @InputTax AS inputTax,@OutputTax AS outputTax,@OutputTax-@InputTax AS netTax,@InputTaxable AS inputTaxable,@OutputTaxable AS outputTaxable FOR JSON PATH,WITHOUT_ARRAY_WRAPPER)) AS totals FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
  SET @ResultJson=COALESCE(@ResultJson,N'{"records":[],"totals":{}}');SET @Message=N'GST transaction report loaded.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ResultJson=N'{"records":[],"totals":{}}';SET @TotalRecord=0;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
