CREATE OR ALTER PROCEDURE dbo.USP_PAYMENTFOLLOWUP_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,
    @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');

    SELECT @TotalRecord=COUNT_BIG(1)
    FROM dbo.PaymentFollowUp f JOIN dbo.DealerCustomer c ON c.Id=f.CustomerId
    WHERE f.IsDeleted=0
      AND (@SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR c.Code LIKE N'%'+@SearchValue+N'%'
        OR f.Note LIKE N'%'+@SearchValue+N'%');

    SET @ResultJson=(SELECT f.Id AS id,f.CustomerId AS customerId,c.Code AS customerCode,c.BusinessName AS customerName,
        f.FollowUpDate AS followUpDate,f.PromisedDate AS promisedDate,f.PromisedAmount AS promisedAmount,
        f.Note AS note,f.Status AS status,f.CreatedAt AS createdAt,
        COALESCE(c.OpeningBalance,0)
          + COALESCE((SELECT SUM(i.BalanceAmount) FROM dbo.SalesInvoice i WHERE i.CustomerId=c.Id),0)
          AS outstandingBalance
        FROM dbo.PaymentFollowUp f JOIN dbo.DealerCustomer c ON c.Id=f.CustomerId
        WHERE f.IsDeleted=0
          AND (@SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR c.Code LIKE N'%'+@SearchValue+N'%'
            OR f.Note LIKE N'%'+@SearchValue+N'%')
        ORDER BY f.PromisedDate ASC,f.Id DESC
        OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');
    SET @Message=N'Payment follow-ups loaded.';
    SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PAYMENTFOLLOWUP_INSERT
    @CustomerId BIGINT,@FollowUpDate DATE,@PromisedDate DATE,@PromisedAmount DECIMAL(18,2),
    @Note NVARCHAR(500)=NULL,@Status NVARCHAR(12)=N'Open',
    @UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer WHERE Id=@CustomerId AND IsDeleted=0) THROW 50921,N'Dealer/customer was not found.',1;
        IF @PromisedAmount<0 THROW 50922,N'Promised amount cannot be negative.',1;
        IF @PromisedDate<@FollowUpDate THROW 50923,N'Promised date cannot be before follow-up date.',1;
        IF @Status NOT IN(N'Open',N'Done') THROW 50924,N'Select a valid follow-up status.',1;
        BEGIN TRANSACTION;
        INSERT dbo.PaymentFollowUp(CustomerId,FollowUpDate,PromisedDate,PromisedAmount,Note,Status,CreatedBy)
        VALUES(@CustomerId,@FollowUpDate,@PromisedDate,@PromisedAmount,NULLIF(LTRIM(RTRIM(@Note)),N''),@Status,@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'PaymentFollowUp',CONVERT(NVARCHAR(120),@ReturnId),N'Create',
            (SELECT @CustomerId AS customerId,@FollowUpDate AS followUpDate,@PromisedDate AS promisedDate,@PromisedAmount AS promisedAmount,@Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;SET @Message=N'Payment follow-up recorded.';SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PAYMENTFOLLOWUP_UPDATE
    @Id BIGINT,@PromisedDate DATE,@PromisedAmount DECIMAL(18,2),
    @Note NVARCHAR(500)=NULL,@Status NVARCHAR(12)=N'Open',
    @UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF @PromisedAmount<0 THROW 50931,N'Promised amount cannot be negative.',1;
        IF @Status NOT IN(N'Open',N'Done') THROW 50932,N'Select a valid follow-up status.',1;
        BEGIN TRANSACTION;
        UPDATE dbo.PaymentFollowUp
        SET PromisedDate=@PromisedDate,PromisedAmount=@PromisedAmount,
            Note=NULLIF(LTRIM(RTRIM(@Note)),N''),Status=@Status,
            UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1
            INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@UserId,N'PaymentFollowUp',CONVERT(NVARCHAR(120),@Id),N'Update',
                (SELECT @PromisedDate AS promisedDate,@PromisedAmount AS promisedAmount,@Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;
        SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Payment follow-up updated.' ELSE N'Payment follow-up was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
