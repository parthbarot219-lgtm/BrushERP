CREATE OR ALTER PROCEDURE dbo.USP_CHARTOFACCOUNT_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'Name',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'Name',N'Code') THEN @SortColumn ELSE N'Name' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.ChartOfAccount WHERE IsDeleted=0 AND (@SearchValue IS NULL OR [Name] LIKE N'%' + @SearchValue + N'%');
    SET @ResultJson=(SELECT Id AS id, [Code] AS code, [Name] AS name, [AccountGroup] AS accountGroup, [Subgroup] AS subgroup, [OpeningBalance] AS openingBalance, [IsSystem] AS isSystem, [Status] AS status, CreatedAt AS createdAt, UpdatedAt AS updatedAt FROM dbo.ChartOfAccount
        WHERE IsDeleted=0 AND (@SearchValue IS NULL OR [Name] LIKE N'%' + @SearchValue + N'%')
        ORDER BY
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN Id END ASC,
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN Id END DESC,
            CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'ASC' THEN [Name] END ASC,
            CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'DESC' THEN [Name] END DESC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'ASC' THEN [Code] END ASC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'DESC' THEN [Code] END DESC,
            Id ASC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'ChartOfAccount records loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_CHARTOFACCOUNT_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT Id AS id, [Code] AS code, [Name] AS name, [AccountGroup] AS accountGroup, [Subgroup] AS subgroup, [OpeningBalance] AS openingBalance, [IsSystem] AS isSystem, [Status] AS status, CreatedAt AS createdAt, UpdatedAt AS updatedAt FROM dbo.ChartOfAccount WHERE Id=@Id AND IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'ChartOfAccount record loaded.' ELSE N'ChartOfAccount record was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_CHARTOFACCOUNT_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        INSERT dbo.ChartOfAccount([Code],[Name],[AccountGroup],[Subgroup],[OpeningBalance],[IsSystem],[Status],CreatedBy) SELECT j.[Code],j.[Name],j.[AccountGroup],j.[Subgroup],j.[OpeningBalance],j.[IsSystem],j.[Status],@ActorId FROM OPENJSON(@PayloadJson) WITH([Code] NVARCHAR(30) '$.code',
            [Name] NVARCHAR(160) '$.name',
            [AccountGroup] NVARCHAR(20) '$.accountGroup',
            [Subgroup] NVARCHAR(100) '$.subgroup',
            [OpeningBalance] DECIMAL(18,2) '$.openingBalance',
            [IsSystem] BIT '$.isSystem',
            [Status] NVARCHAR(12) '$.status') AS j;
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'ChartOfAccount',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=N'ChartOfAccount record created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_CHARTOFACCOUNT_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        UPDATE t SET [Code]=j.[Code],
            [Name]=j.[Name],
            [AccountGroup]=j.[AccountGroup],
            [Subgroup]=j.[Subgroup],
            [OpeningBalance]=j.[OpeningBalance],
            [IsSystem]=j.[IsSystem],
            [Status]=j.[Status],UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        FROM dbo.ChartOfAccount AS t CROSS APPLY OPENJSON(@PayloadJson) WITH([Code] NVARCHAR(30) '$.code',
            [Name] NVARCHAR(160) '$.name',
            [AccountGroup] NVARCHAR(20) '$.accountGroup',
            [Subgroup] NVARCHAR(100) '$.subgroup',
            [OpeningBalance] DECIMAL(18,2) '$.openingBalance',
            [IsSystem] BIT '$.isSystem',
            [Status] NVARCHAR(12) '$.status') AS j
        WHERE t.Id=@Id AND t.IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END; SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'ChartOfAccount',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'ChartOfAccount record updated.' ELSE N'ChartOfAccount record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_CHARTOFACCOUNT_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.ChartOfAccount SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@DeletedBy,N'ChartOfAccount',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_CHARTOFACCOUNT_DELETE"}');
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'ChartOfAccount record archived.' ELSE N'ChartOfAccount record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
