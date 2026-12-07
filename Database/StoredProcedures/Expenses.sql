CREATE OR ALTER PROCEDURE dbo.USP_EXPENSE_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.Expense e WHERE @SearchValue IS NULL OR e.ExpenseNumber LIKE N'%'+@SearchValue+N'%' OR e.Category LIKE N'%'+@SearchValue+N'%' OR e.PaymentMode LIKE N'%'+@SearchValue+N'%' OR e.Note LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT e.Id AS id,e.ExpenseNumber AS expenseNumber,e.ExpenseDate AS expenseDate,e.Category AS category,e.PaymentMode AS paymentMode,e.Amount AS amount,e.Note AS note,e.ExpenseAccountId AS expenseAccountId,ea.Code AS expenseAccountCode,ea.Name AS expenseAccountName,e.PaymentAccountId AS paymentAccountId,pa.Code AS paymentAccountCode,pa.Name AS paymentAccountName,v.VoucherNumber AS voucherNumber,e.CreatedBy AS createdBy,e.CreatedAt AS createdAt FROM dbo.Expense e LEFT JOIN dbo.ChartOfAccount ea ON ea.Id=e.ExpenseAccountId LEFT JOIN dbo.ChartOfAccount pa ON pa.Id=e.PaymentAccountId LEFT JOIN dbo.AccountingVoucher v ON v.SourceModule=N'Expense' AND v.SourceRecordId=e.Id WHERE @SearchValue IS NULL OR e.ExpenseNumber LIKE N'%'+@SearchValue+N'%' OR e.Category LIKE N'%'+@SearchValue+N'%' OR e.PaymentMode LIKE N'%'+@SearchValue+N'%' OR e.Note LIKE N'%'+@SearchValue+N'%' ORDER BY e.ExpenseDate DESC,e.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Expenses loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_EXPENSE_INSERT
 @ExpenseDate DATE,@Category NVARCHAR(80),@PaymentMode NVARCHAR(20),@Amount DECIMAL(18,2),@ExpenseAccountId BIGINT,@PaymentAccountId BIGINT,@Note NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  SET @Category=NULLIF(LTRIM(RTRIM(@Category)),N'');
  IF @Category IS NULL THROW 50841,N'Expense category is required.',1;
  IF @Amount<=0 THROW 50842,N'Expense amount must be greater than zero.',1;
  IF @PaymentMode NOT IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque') THROW 50843,N'Select a supported payment mode.',1;
  IF @ExpenseAccountId=@PaymentAccountId THROW 50844,N'Expense and payment accounts must be different.',1;
  BEGIN TRANSACTION;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ExpenseAccountId AND AccountGroup=N'Expenses' AND Status=N'Active' AND IsDeleted=0) THROW 50845,N'Select an active expense account.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WITH(UPDLOCK,HOLDLOCK) WHERE Id=@PaymentAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0) THROW 50846,N'Select an active cash, bank, or other asset account.',1;
  INSERT dbo.Expense(ExpenseDate,Category,PaymentMode,Amount,Note,ExpenseAccountId,PaymentAccountId,CreatedBy) VALUES(@ExpenseDate,@Category,@PaymentMode,@Amount,NULLIF(LTRIM(RTRIM(@Note)),N''),@ExpenseAccountId,@PaymentAccountId,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,Narration,Reference,SourceModule,SourceRecordId,SourceComponent,CreatedBy) SELECT @ExpenseDate,N'Payment',@ExpenseAccountId,@PaymentAccountId,@Amount,LEFT(CONCAT(@Category,CASE WHEN NULLIF(LTRIM(RTRIM(@Note)),N'') IS NULL THEN N'' ELSE N' - '+LTRIM(RTRIM(@Note)) END),300),ExpenseNumber,N'Expense',@ReturnId,N'Primary',@UserId FROM dbo.Expense WHERE Id=@ReturnId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'Expense',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @ExpenseDate AS expenseDate,@Category AS category,@PaymentMode AS paymentMode,@Amount AS amount,@ExpenseAccountId AS expenseAccountId,@PaymentAccountId AS paymentAccountId,@ReturnId AS sourceRecordId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Expense recorded.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
