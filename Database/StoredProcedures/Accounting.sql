CREATE OR ALTER PROCEDURE dbo.USP_ACCOUNTINGVOUCHER_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.AccountingVoucher v WHERE @SearchValue IS NULL OR v.VoucherNumber LIKE N'%'+@SearchValue+N'%' OR v.VoucherType LIKE N'%'+@SearchValue+N'%' OR v.Narration LIKE N'%'+@SearchValue+N'%' OR v.Reference LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT v.Id AS id,v.VoucherNumber AS voucherNumber,v.VoucherDate AS voucherDate,v.VoucherType AS voucherType,v.DebitAccountId AS debitAccountId,da.Code AS debitAccountCode,da.Name AS debitAccountName,v.CreditAccountId AS creditAccountId,ca.Code AS creditAccountCode,ca.Name AS creditAccountName,v.Amount AS amount,v.PartyType AS partyType,COALESCE(c.Id,s.Id) AS partyId,COALESCE(c.BusinessName,s.Name) AS partyName,v.PartySide AS partySide,v.Narration AS narration,v.Reference AS reference,v.SourceModule AS sourceModule,v.SourceRecordId AS sourceRecordId,v.SourceComponent AS sourceComponent FROM dbo.AccountingVoucher v JOIN dbo.ChartOfAccount da ON da.Id=v.DebitAccountId JOIN dbo.ChartOfAccount ca ON ca.Id=v.CreditAccountId LEFT JOIN dbo.DealerCustomer c ON c.Id=v.CustomerId LEFT JOIN dbo.Supplier s ON s.Id=v.SupplierId WHERE @SearchValue IS NULL OR v.VoucherNumber LIKE N'%'+@SearchValue+N'%' OR v.VoucherType LIKE N'%'+@SearchValue+N'%' OR v.Narration LIKE N'%'+@SearchValue+N'%' OR v.Reference LIKE N'%'+@SearchValue+N'%' ORDER BY v.VoucherDate DESC,v.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Accounting vouchers loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_ACCOUNTINGVOUCHER_INSERT
 @VoucherDate DATE,@VoucherType NVARCHAR(16),@DebitAccountId BIGINT,@CreditAccountId BIGINT,@Amount DECIMAL(18,2),@PartyType NVARCHAR(10)=NULL,@PartyId BIGINT=NULL,@PartySide NVARCHAR(6)=NULL,@Narration NVARCHAR(300),@Reference NVARCHAR(120)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @Amount<=0 THROW 50801,N'Voucher amount must be greater than zero.',1;
  IF @DebitAccountId=@CreditAccountId THROW 50802,N'Debit and credit accounts must be different.',1;
  IF @VoucherType NOT IN(N'Journal',N'Payment',N'Receipt',N'Contra',N'Purchase',N'Sales',N'Debit Note',N'Credit Note') THROW 50803,N'Select a valid voucher type.',1;
  IF NULLIF(LTRIM(RTRIM(@Narration)),N'') IS NULL THROW 50804,N'Voucher narration is required.',1;
  IF (@PartyType IS NULL AND (@PartyId IS NOT NULL OR @PartySide IS NOT NULL)) OR (@PartyType IS NOT NULL AND (@PartyId IS NULL OR @PartySide NOT IN(N'Debit',N'Credit'))) THROW 50805,N'Party, party type, and debit/credit side must be supplied together.',1;
  IF @PartyType IS NOT NULL AND @PartyType NOT IN(N'Customer',N'Supplier') THROW 50806,N'Party type must be Customer or Supplier.',1;
  BEGIN TRANSACTION;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@DebitAccountId AND Status=N'Active' AND IsDeleted=0) THROW 50807,N'Debit account is unavailable.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@CreditAccountId AND Status=N'Active' AND IsDeleted=0) THROW 50808,N'Credit account is unavailable.',1;
  IF @PartyType=N'Customer' AND NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PartyId AND IsDeleted=0) THROW 50809,N'Customer party was not found.',1;
  IF @PartyType=N'Supplier' AND NOT EXISTS(SELECT 1 FROM dbo.Supplier WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PartyId AND IsDeleted=0) THROW 50810,N'Supplier party was not found.',1;
  INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,PartyType,CustomerId,SupplierId,PartySide,Narration,Reference,CreatedBy)
  VALUES(@VoucherDate,@VoucherType,@DebitAccountId,@CreditAccountId,@Amount,@PartyType,CASE WHEN @PartyType=N'Customer' THEN @PartyId END,CASE WHEN @PartyType=N'Supplier' THEN @PartyId END,@PartySide,LTRIM(RTRIM(@Narration)),NULLIF(LTRIM(RTRIM(@Reference)),N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'AccountingVoucher',CONVERT(NVARCHAR(120),@ReturnId),N'Post',(SELECT @VoucherType AS voucherType,@DebitAccountId AS debitAccountId,@CreditAccountId AS creditAccountId,@Amount AS amount,@PartyType AS partyType,@PartyId AS partyId,@PartySide AS partySide FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Balanced accounting voucher posted.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_TRIALBALANCE_REPORT
 @FromDate DATE=NULL,@ToDate DATE=NULL,@AccountGroup NVARCHAR(20)=NULL,@SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @AccountGroup=NULLIF(LTRIM(RTRIM(@AccountGroup)),N'');SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 BEGIN TRY
  IF @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND @FromDate>@ToDate THROW 50831,N'From date cannot be after to date.',1;
  IF @AccountGroup IS NOT NULL AND @AccountGroup NOT IN(N'Assets',N'Liabilities',N'Capital',N'Income',N'Expenses') THROW 50832,N'Account group is invalid.',1;
  CREATE TABLE #TrialBalance(AccountId BIGINT NOT NULL,Code NVARCHAR(30) NOT NULL,Name NVARCHAR(160) NOT NULL,AccountGroup NVARCHAR(20) NOT NULL,OpeningDebit DECIMAL(18,2) NOT NULL,OpeningCredit DECIMAL(18,2) NOT NULL,PeriodDebit DECIMAL(18,2) NOT NULL,PeriodCredit DECIMAL(18,2) NOT NULL,ClosingDebit DECIMAL(18,2) NOT NULL,ClosingCredit DECIMAL(18,2) NOT NULL);
  INSERT #TrialBalance
  SELECT a.Id,a.Code,a.Name,a.AccountGroup,
   CASE WHEN opening.SignedOpening>0 THEN opening.SignedOpening ELSE 0 END,CASE WHEN opening.SignedOpening<0 THEN -opening.SignedOpening ELSE 0 END,
   activity.PeriodDebit,activity.PeriodCredit,
   CASE WHEN opening.SignedOpening+activity.PeriodDebit-activity.PeriodCredit>0 THEN opening.SignedOpening+activity.PeriodDebit-activity.PeriodCredit ELSE 0 END,
   CASE WHEN opening.SignedOpening+activity.PeriodDebit-activity.PeriodCredit<0 THEN -(opening.SignedOpening+activity.PeriodDebit-activity.PeriodCredit) ELSE 0 END
  FROM dbo.ChartOfAccount a
  CROSS APPLY(SELECT
    COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND @FromDate IS NOT NULL AND v.VoucherDate<@FromDate AND (@ToDate IS NULL OR v.VoucherDate<=@ToDate)),0)
    -COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND @FromDate IS NOT NULL AND v.VoucherDate<@FromDate AND (@ToDate IS NULL OR v.VoucherDate<=@ToDate)),0) AS PriorSigned) prior
  CROSS APPLY(SELECT CASE WHEN a.AccountGroup IN(N'Assets',N'Expenses') THEN a.OpeningBalance ELSE -a.OpeningBalance END+prior.PriorSigned AS SignedOpening) opening
  CROSS APPLY(SELECT
    COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND (@FromDate IS NULL OR v.VoucherDate>=@FromDate) AND (@ToDate IS NULL OR v.VoucherDate<=@ToDate)),0) AS PeriodDebit,
    COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND (@FromDate IS NULL OR v.VoucherDate>=@FromDate) AND (@ToDate IS NULL OR v.VoucherDate<=@ToDate)),0) AS PeriodCredit) activity
  WHERE a.IsDeleted=0 AND (@AccountGroup IS NULL OR a.AccountGroup=@AccountGroup) AND (@SearchValue IS NULL OR a.Code LIKE N'%'+@SearchValue+N'%' OR a.Name LIKE N'%'+@SearchValue+N'%');
  SELECT @TotalRecord=COUNT_BIG(1) FROM #TrialBalance;
  DECLARE @OpeningDebit DECIMAL(18,2),@OpeningCredit DECIMAL(18,2),@PeriodDebit DECIMAL(18,2),@PeriodCredit DECIMAL(18,2),@ClosingDebit DECIMAL(18,2),@ClosingCredit DECIMAL(18,2);
  SELECT @OpeningDebit=COALESCE(SUM(OpeningDebit),0),@OpeningCredit=COALESCE(SUM(OpeningCredit),0),@PeriodDebit=COALESCE(SUM(PeriodDebit),0),@PeriodCredit=COALESCE(SUM(PeriodCredit),0),@ClosingDebit=COALESCE(SUM(ClosingDebit),0),@ClosingCredit=COALESCE(SUM(ClosingCredit),0) FROM #TrialBalance;
  SELECT @ResultJson=(SELECT @FromDate AS fromDate,@ToDate AS toDate,JSON_QUERY((SELECT AccountId AS accountId,Code AS code,Name AS name,AccountGroup AS accountGroup,OpeningDebit AS openingDebit,OpeningCredit AS openingCredit,PeriodDebit AS periodDebit,PeriodCredit AS periodCredit,ClosingDebit AS closingDebit,ClosingCredit AS closingCredit FROM #TrialBalance ORDER BY AccountGroup,Code,AccountId OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH)) AS entries,JSON_QUERY((SELECT @OpeningDebit AS openingDebit,@OpeningCredit AS openingCredit,@PeriodDebit AS periodDebit,@PeriodCredit AS periodCredit,@ClosingDebit AS closingDebit,@ClosingCredit AS closingCredit,@ClosingDebit-@ClosingCredit AS difference FOR JSON PATH,WITHOUT_ARRAY_WRAPPER)) AS totals FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
  SET @ResultJson=COALESCE(@ResultJson,N'{"entries":[],"totals":{}}');SET @Message=N'Trial balance calculated from chart opening balances and posted vouchers.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @TotalRecord=0;SET @ResultJson=N'{"entries":[],"totals":{}}';SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_PARTYLEDGER_LIST
 @PartyType NVARCHAR(10),@PartyId BIGINT,@FromDate DATE=NULL,@ToDate DATE=NULL,@SearchValue NVARCHAR(160)=NULL,@PageSize INT=50,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 50 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 BEGIN TRY
  IF @PartyType NOT IN(N'Customer',N'Supplier') THROW 50821,N'Party type must be Customer or Supplier.',1;
  IF @FromDate IS NOT NULL AND @ToDate IS NOT NULL AND @FromDate>@ToDate THROW 50822,N'From date cannot be after to date.',1;
  DECLARE @PartyName NVARCHAR(160),@Opening DECIMAL(18,2),@Rows BIGINT;
  CREATE TABLE #Ledger(TransactionDate DATE NOT NULL,Reference NVARCHAR(120) NOT NULL,Description NVARCHAR(300) NOT NULL,Debit DECIMAL(18,2) NOT NULL,Credit DECIMAL(18,2) NOT NULL,SourceOrder INT NOT NULL,SourceId BIGINT NOT NULL);
  IF @PartyType=N'Customer'
  BEGIN
   SELECT @PartyName=BusinessName,@Opening=OpeningBalance FROM dbo.DealerCustomer WHERE Id=@PartyId AND IsDeleted=0;
   IF @PartyName IS NULL THROW 50823,N'Customer party was not found.',1;
   INSERT #Ledger SELECT InvoiceDate,InvoiceNumber,N'Sales invoice',InvoiceTotal,0,10,Id FROM dbo.SalesInvoice WHERE CustomerId=@PartyId;
   INSERT #Ledger SELECT r.ReceiptDate,r.ReceiptNumber,CONCAT(N'Receipt applied to ',i.InvoiceNumber),0,a.Amount,20,a.Id FROM dbo.SalesReceiptAllocation a JOIN dbo.SalesReceipt r ON r.Id=a.SalesReceiptId JOIN dbo.SalesInvoice i ON i.Id=a.SalesInvoiceId WHERE r.CustomerId=@PartyId;
   INSERT #Ledger SELECT ReturnDate,CreditNoteNumber,N'Sales return credit note',0,CreditAmount,30,Id FROM dbo.SalesReturn WHERE CustomerId=@PartyId;
   INSERT #Ledger SELECT VoucherDate,VoucherNumber,CONCAT(N'Voucher · ',Narration),CASE WHEN PartySide=N'Debit' THEN Amount ELSE 0 END,CASE WHEN PartySide=N'Credit' THEN Amount ELSE 0 END,40,Id FROM dbo.AccountingVoucher WHERE CustomerId=@PartyId;
  END
  ELSE
  BEGIN
   SELECT @PartyName=Name,@Opening=-OpeningBalance FROM dbo.Supplier WHERE Id=@PartyId AND IsDeleted=0;
   IF @PartyName IS NULL THROW 50824,N'Supplier party was not found.',1;
   INSERT #Ledger SELECT i.InvoiceDate,i.InvoiceNumber,N'Purchase invoice',0,i.TotalAmount,10,i.Id FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder o ON o.Id=i.PurchaseOrderId WHERE o.SupplierId=@PartyId;
   INSERT #Ledger SELECT PaymentDate,CONCAT(N'SPM-',Id),COALESCE(Remarks,N'Supplier payment'),Amount,0,20,Id FROM dbo.SupplierPayment WHERE SupplierId=@PartyId;
   INSERT #Ledger SELECT r.ReturnDate,CONCAT(N'PR-',r.Id),N'Purchase return debit note',r.DebitAmount,0,30,r.Id FROM dbo.PurchaseReturn r JOIN dbo.PurchaseOrder o ON o.Id=r.PurchaseOrderId WHERE o.SupplierId=@PartyId;
   INSERT #Ledger SELECT VoucherDate,VoucherNumber,CONCAT(N'Voucher · ',Narration),CASE WHEN PartySide=N'Debit' THEN Amount ELSE 0 END,CASE WHEN PartySide=N'Credit' THEN Amount ELSE 0 END,40,Id FROM dbo.AccountingVoucher WHERE SupplierId=@PartyId;
  END;
  SET @Opening=@Opening+COALESCE((SELECT SUM(Debit-Credit) FROM #Ledger WHERE (@FromDate IS NOT NULL AND TransactionDate<@FromDate)),0);
  DELETE FROM #Ledger WHERE (@FromDate IS NOT NULL AND TransactionDate<@FromDate) OR (@ToDate IS NOT NULL AND TransactionDate>@ToDate);
  SELECT @TotalRecord=COUNT_BIG(1) FROM #Ledger WHERE @SearchValue IS NULL OR Reference LIKE N'%'+@SearchValue+N'%' OR Description LIKE N'%'+@SearchValue+N'%';
  ;WITH Running AS(SELECT TransactionDate,Reference,Description,Debit,Credit,SourceOrder,SourceId,@Opening+SUM(Debit-Credit) OVER(ORDER BY TransactionDate,SourceOrder,SourceId ROWS UNBOUNDED PRECEDING) AS RunningBalance FROM #Ledger)
  SELECT @ResultJson=(SELECT @PartyType AS partyType,@PartyId AS partyId,@PartyName AS partyName,ABS(@Opening) AS openingBalance,CASE WHEN @Opening>0 THEN N'Debit' WHEN @Opening<0 THEN N'Credit' ELSE N'None' END AS openingSide,JSON_QUERY((SELECT TransactionDate AS transactionDate,Reference AS reference,Description AS description,Debit AS debit,Credit AS credit,ABS(RunningBalance) AS balance,CASE WHEN RunningBalance>0 THEN N'Debit' WHEN RunningBalance<0 THEN N'Credit' ELSE N'None' END AS balanceSide FROM Running WHERE @SearchValue IS NULL OR Reference LIKE N'%'+@SearchValue+N'%' OR Description LIKE N'%'+@SearchValue+N'%' ORDER BY TransactionDate,SourceOrder,SourceId OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH)) AS entries FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
  SET @ResultJson=COALESCE(@ResultJson,N'{}');SET @Message=N'Party ledger loaded from persisted transactions.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @TotalRecord=0;SET @ResultJson=N'{}';SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
