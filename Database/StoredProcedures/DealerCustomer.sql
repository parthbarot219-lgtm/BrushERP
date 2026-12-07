CREATE OR ALTER PROCEDURE dbo.USP_DEALERCUSTOMER_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'BusinessName',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'BusinessName',N'Code') THEN @SortColumn ELSE N'BusinessName' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.DealerCustomer WHERE IsDeleted=0 AND (@SearchValue IS NULL OR [BusinessName] LIKE N'%' + @SearchValue + N'%');
    SET @ResultJson=(SELECT Id AS id, [Code] AS code, [BusinessName] AS businessName, [ContactPerson] AS contactPerson, [Mobile] AS mobile, [Whatsapp] AS whatsapp, [Email] AS email, [Gstin] AS gstin, [State] AS state, [City] AS city, [Address] AS address, [CreditLimit] AS creditLimit, [PaymentTerms] AS paymentTerms, [Category] AS category, [OpeningBalance] AS openingBalance, [Status] AS status, CreatedAt AS createdAt, UpdatedAt AS updatedAt FROM dbo.DealerCustomer
        WHERE IsDeleted=0 AND (@SearchValue IS NULL OR [BusinessName] LIKE N'%' + @SearchValue + N'%')
        ORDER BY
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN Id END ASC,
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN Id END DESC,
            CASE WHEN @SortColumn=N'BusinessName' AND @SortDirection=N'ASC' THEN [BusinessName] END ASC,
            CASE WHEN @SortColumn=N'BusinessName' AND @SortDirection=N'DESC' THEN [BusinessName] END DESC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'ASC' THEN [Code] END ASC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'DESC' THEN [Code] END DESC,
            Id ASC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'DealerCustomer records loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_DEALERCUSTOMER_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT Id AS id, [Code] AS code, [BusinessName] AS businessName, [ContactPerson] AS contactPerson, [Mobile] AS mobile, [Whatsapp] AS whatsapp, [Email] AS email, [Gstin] AS gstin, [State] AS state, [City] AS city, [Address] AS address, [CreditLimit] AS creditLimit, [PaymentTerms] AS paymentTerms, [Category] AS category, [OpeningBalance] AS openingBalance, [Status] AS status, CreatedAt AS createdAt, UpdatedAt AS updatedAt FROM dbo.DealerCustomer WHERE Id=@Id AND IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'DealerCustomer record loaded.' ELSE N'DealerCustomer record was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_DEALERCUSTOMER_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        INSERT dbo.DealerCustomer([Code],[BusinessName],[ContactPerson],[Mobile],[Whatsapp],[Email],[Gstin],[State],[City],[Address],[CreditLimit],[PaymentTerms],[Category],[OpeningBalance],[Status],CreatedBy) SELECT j.[Code],j.[BusinessName],j.[ContactPerson],j.[Mobile],j.[Whatsapp],j.[Email],j.[Gstin],j.[State],j.[City],j.[Address],j.[CreditLimit],j.[PaymentTerms],j.[Category],j.[OpeningBalance],j.[Status],@ActorId FROM OPENJSON(@PayloadJson) WITH([Code] NVARCHAR(50) '$.code',
            [BusinessName] NVARCHAR(160) '$.businessName',
            [ContactPerson] NVARCHAR(120) '$.contactPerson',
            [Mobile] NVARCHAR(25) '$.mobile',
            [Whatsapp] NVARCHAR(25) '$.whatsapp',
            [Email] NVARCHAR(254) '$.email',
            [Gstin] NVARCHAR(20) '$.gstin',
            [State] NVARCHAR(80) '$.state',
            [City] NVARCHAR(80) '$.city',
            [Address] NVARCHAR(300) '$.address',
            [CreditLimit] DECIMAL(18,2) '$.creditLimit',
            [PaymentTerms] NVARCHAR(25) '$.paymentTerms',
            [Category] NVARCHAR(24) '$.category',
            [OpeningBalance] DECIMAL(18,2) '$.openingBalance',
            [Status] NVARCHAR(12) '$.status') AS j;
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'DealerCustomer',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=N'DealerCustomer record created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_DEALERCUSTOMER_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        UPDATE t SET [Code]=j.[Code],
            [BusinessName]=j.[BusinessName],
            [ContactPerson]=j.[ContactPerson],
            [Mobile]=j.[Mobile],
            [Whatsapp]=j.[Whatsapp],
            [Email]=j.[Email],
            [Gstin]=j.[Gstin],
            [State]=j.[State],
            [City]=j.[City],
            [Address]=j.[Address],
            [CreditLimit]=j.[CreditLimit],
            [PaymentTerms]=j.[PaymentTerms],
            [Category]=j.[Category],
            [OpeningBalance]=j.[OpeningBalance],
            [Status]=j.[Status],UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        FROM dbo.DealerCustomer AS t CROSS APPLY OPENJSON(@PayloadJson) WITH([Code] NVARCHAR(50) '$.code',
            [BusinessName] NVARCHAR(160) '$.businessName',
            [ContactPerson] NVARCHAR(120) '$.contactPerson',
            [Mobile] NVARCHAR(25) '$.mobile',
            [Whatsapp] NVARCHAR(25) '$.whatsapp',
            [Email] NVARCHAR(254) '$.email',
            [Gstin] NVARCHAR(20) '$.gstin',
            [State] NVARCHAR(80) '$.state',
            [City] NVARCHAR(80) '$.city',
            [Address] NVARCHAR(300) '$.address',
            [CreditLimit] DECIMAL(18,2) '$.creditLimit',
            [PaymentTerms] NVARCHAR(25) '$.paymentTerms',
            [Category] NVARCHAR(24) '$.category',
            [OpeningBalance] DECIMAL(18,2) '$.openingBalance',
            [Status] NVARCHAR(12) '$.status') AS j
        WHERE t.Id=@Id AND t.IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END; SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'DealerCustomer',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'DealerCustomer record updated.' ELSE N'DealerCustomer record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_DEALERCUSTOMER_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.DealerCustomer SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@DeletedBy,N'DealerCustomer',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_DEALERCUSTOMER_DELETE"}');
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'DealerCustomer record archived.' ELSE N'DealerCustomer record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
