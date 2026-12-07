CREATE OR ALTER PROCEDURE dbo.USP_COMPANYBRANCH_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'Name',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'Name') THEN @SortColumn ELSE N'Name' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.CompanyBranch WHERE IsDeleted=0 AND (@SearchValue IS NULL OR [Name] LIKE N'%' + @SearchValue + N'%');
    SET @ResultJson=(SELECT Id AS id, [ParentId] AS parentId, [Name] AS name, [Type] AS type, [City] AS city, [State] AS state, [Gstin] AS gstin, [Address] AS address, [Phone] AS phone, [Email] AS email, [Status] AS status, CreatedAt AS createdAt, UpdatedAt AS updatedAt FROM dbo.CompanyBranch
        WHERE IsDeleted=0 AND (@SearchValue IS NULL OR [Name] LIKE N'%' + @SearchValue + N'%')
        ORDER BY
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN Id END ASC,
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN Id END DESC,
            CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'ASC' THEN [Name] END ASC,
            CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'DESC' THEN [Name] END DESC,
            Id ASC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'CompanyBranch records loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_COMPANYBRANCH_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT Id AS id, [ParentId] AS parentId, [Name] AS name, [Type] AS type, [City] AS city, [State] AS state, [Gstin] AS gstin, [Address] AS address, [Phone] AS phone, [Email] AS email, [Status] AS status, CreatedAt AS createdAt, UpdatedAt AS updatedAt FROM dbo.CompanyBranch WHERE Id=@Id AND IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'CompanyBranch record loaded.' ELSE N'CompanyBranch record was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_COMPANYBRANCH_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        INSERT dbo.CompanyBranch([ParentId],[Name],[Type],[City],[State],[Gstin],[Address],[Phone],[Email],[Status],CreatedBy) SELECT j.[ParentId],j.[Name],j.[Type],j.[City],j.[State],j.[Gstin],j.[Address],j.[Phone],j.[Email],j.[Status],@ActorId FROM OPENJSON(@PayloadJson) WITH([ParentId] BIGINT '$.parentId',
            [Name] NVARCHAR(160) '$.name',
            [Type] NVARCHAR(20) '$.type',
            [City] NVARCHAR(80) '$.city',
            [State] NVARCHAR(80) '$.state',
            [Gstin] NVARCHAR(20) '$.gstin',
            [Address] NVARCHAR(300) '$.address',
            [Phone] NVARCHAR(25) '$.phone',
            [Email] NVARCHAR(254) '$.email',
            [Status] NVARCHAR(12) '$.status') AS j;
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'CompanyBranch',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=N'CompanyBranch record created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_COMPANYBRANCH_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        UPDATE t SET [ParentId]=j.[ParentId],
            [Name]=j.[Name],
            [Type]=j.[Type],
            [City]=j.[City],
            [State]=j.[State],
            [Gstin]=j.[Gstin],
            [Address]=j.[Address],
            [Phone]=j.[Phone],
            [Email]=j.[Email],
            [Status]=j.[Status],UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        FROM dbo.CompanyBranch AS t CROSS APPLY OPENJSON(@PayloadJson) WITH([ParentId] BIGINT '$.parentId',
            [Name] NVARCHAR(160) '$.name',
            [Type] NVARCHAR(20) '$.type',
            [City] NVARCHAR(80) '$.city',
            [State] NVARCHAR(80) '$.state',
            [Gstin] NVARCHAR(20) '$.gstin',
            [Address] NVARCHAR(300) '$.address',
            [Phone] NVARCHAR(25) '$.phone',
            [Email] NVARCHAR(254) '$.email',
            [Status] NVARCHAR(12) '$.status') AS j
        WHERE t.Id=@Id AND t.IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END; SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'CompanyBranch',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'CompanyBranch record updated.' ELSE N'CompanyBranch record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_COMPANYBRANCH_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.CompanyBranch SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@DeletedBy,N'CompanyBranch',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_COMPANYBRANCH_DELETE"}');
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'CompanyBranch record archived.' ELSE N'CompanyBranch record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
