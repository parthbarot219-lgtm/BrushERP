CREATE OR ALTER PROCEDURE dbo.USP_WORKERATTENDANCE_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1)
    FROM dbo.WorkerAttendance a
    INNER JOIN dbo.Worker w ON w.Id=a.WorkerId
    WHERE a.IsDeleted=0 AND (@SearchValue IS NULL OR w.Name LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT a.Id AS id,a.WorkerId AS workerId,w.Name AS workerName,a.AttendanceDate AS attendanceDate,
        a.AttendanceStatus AS attendanceStatus,a.OverTimeHours AS overTimeHours,a.Remarks AS remarks,a.CreatedAt AS createdAt
        FROM dbo.WorkerAttendance a INNER JOIN dbo.Worker w ON w.Id=a.WorkerId
        WHERE a.IsDeleted=0 AND (@SearchValue IS NULL OR w.Name LIKE N'%'+@SearchValue+N'%')
        ORDER BY a.AttendanceDate DESC,a.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Worker attendance records loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_WORKERATTENDANCE_INSERT
    @WorkerId BIGINT,@AttendanceDate DATE,@AttendanceStatus NVARCHAR(20),@OverTimeHours DECIMAL(5,2)=0,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS(SELECT 1 FROM dbo.Worker WHERE Id=@WorkerId AND IsDeleted=0) THROW 50001,N'Active worker was not found.',1;
        IF @AttendanceStatus NOT IN(N'Present',N'Half Day',N'Absent',N'Paid Leave') THROW 50002,N'Invalid attendance status.',1;
        IF @OverTimeHours<0 THROW 50003,N'Overtime hours cannot be negative.',1;
        BEGIN TRANSACTION;
        INSERT dbo.WorkerAttendance(WorkerId,AttendanceDate,AttendanceStatus,OverTimeHours,Remarks,CreatedBy)
        VALUES(@WorkerId,@AttendanceDate,@AttendanceStatus,@OverTimeHours,@Remarks,@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'Worker Attendance',CONVERT(NVARCHAR(120),@ReturnId),N'Create',
            (SELECT @WorkerId AS workerId,@AttendanceDate AS attendanceDate,@AttendanceStatus AS attendanceStatus,@OverTimeHours AS overTimeHours FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;SET @Message=N'Attendance recorded.';SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'Attendance for this worker and date already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_WORKERPAYMENT_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1)
    FROM dbo.WorkerPayment p INNER JOIN dbo.Worker w ON w.Id=p.WorkerId
    WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR w.Name LIKE N'%'+@SearchValue+N'%' OR p.Reference LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT p.Id AS id,p.WorkerId AS workerId,w.Name AS workerName,p.PaymentDate AS paymentDate,
        p.PaymentType AS paymentType,p.PaymentMode AS paymentMode,p.Amount AS amount,p.Reference AS reference,p.Remarks AS remarks,
        p.VoucherId AS voucherId,p.CreatedAt AS createdAt
        FROM dbo.WorkerPayment p INNER JOIN dbo.Worker w ON w.Id=p.WorkerId
        WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR w.Name LIKE N'%'+@SearchValue+N'%' OR p.Reference LIKE N'%'+@SearchValue+N'%')
        ORDER BY p.PaymentDate DESC,p.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Worker payments loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_WORKERPAYMENT_INSERT
    @WorkerId BIGINT,@PaymentDate DATE,@PaymentType NVARCHAR(20),@PaymentMode NVARCHAR(20),@Amount DECIMAL(18,2),
    @Reference NVARCHAR(120)=NULL,@Remarks NVARCHAR(500)=NULL,@WagesPayableAccountId BIGINT=NULL,@PaymentAccountId BIGINT=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS(SELECT 1 FROM dbo.Worker WHERE Id=@WorkerId AND IsDeleted=0) THROW 50004,N'Active worker was not found.',1;
        IF @PaymentType NOT IN(N'Advance',N'Salary',N'Piece Wage') THROW 50005,N'Invalid payment type.',1;
        IF @PaymentMode NOT IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque') THROW 50006,N'Invalid payment mode.',1;
        IF @Amount<=0 THROW 50007,N'Payment amount must be greater than zero.',1;
        IF @WagesPayableAccountId IS NULL OR @PaymentAccountId IS NULL THROW 50008,N'Wages payable and payment accounts are required.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WHERE Id=@WagesPayableAccountId AND Status=N'Active' AND IsDeleted=0)
            THROW 50009,N'Wages payable account was not found.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.ChartOfAccount WHERE Id=@PaymentAccountId AND AccountGroup=N'Assets' AND Status=N'Active' AND IsDeleted=0)
            THROW 50010,N'Payment account must be an active asset account.',1;
        BEGIN TRANSACTION;
        DECLARE @VoucherId BIGINT,@VoucherNumber NVARCHAR(30),@Narration NVARCHAR(300);
        SET @Narration=CONCAT(N'Worker ',@PaymentType,N' payment');
        EXEC dbo.USP_ACCOUNTINGVOUCHER_INSERT
            @VoucherDate=@PaymentDate,@VoucherType=N'Payment',@DebitAccountId=@WagesPayableAccountId,@CreditAccountId=@PaymentAccountId,
            @Amount=@Amount,@PartyType=NULL,@PartyId=NULL,@PartySide=NULL,
            @Narration=@Narration,@Reference=@Reference,@UserId=@UserId,
            @ReturnId=@VoucherId OUTPUT,@Message=@Message OUTPUT,@IsSucceeded=@IsSucceeded OUTPUT;
        IF @IsSucceeded<>1 THROW 50011,@Message,1;
        INSERT dbo.WorkerPayment(WorkerId,PaymentDate,PaymentType,PaymentMode,Amount,Reference,Remarks,WagesPayableAccountId,PaymentAccountId,VoucherId,CreatedBy)
        VALUES(@WorkerId,@PaymentDate,@PaymentType,@PaymentMode,@Amount,@Reference,@Remarks,@WagesPayableAccountId,@PaymentAccountId,@VoucherId,@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'Worker Payment',CONVERT(NVARCHAR(120),@ReturnId),N'Create',
            (SELECT @WorkerId AS workerId,@PaymentDate AS paymentDate,@PaymentType AS paymentType,@Amount AS amount,@VoucherId AS voucherId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;SET @Message=N'Worker payment recorded.';SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER()>=50000 THEN ERROR_MESSAGE() ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO
