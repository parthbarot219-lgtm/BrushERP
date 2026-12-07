CREATE OR ALTER PROCEDURE dbo.USP_APPUSER_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'FullName',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'FullName',N'Username') THEN @SortColumn ELSE N'FullName' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.AppUser
    WHERE IsDeleted=0 AND (@SearchValue IS NULL OR Username LIKE N'%'+@SearchValue+N'%' OR FullName LIKE N'%'+@SearchValue+N'%' OR Role LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT Id AS id,Username AS username,FullName AS fullName,Phone AS phone,Role AS role,Status AS status,CreatedAt AS createdAt,UpdatedAt AS updatedAt
        FROM dbo.AppUser
        WHERE IsDeleted=0 AND (@SearchValue IS NULL OR Username LIKE N'%'+@SearchValue+N'%' OR FullName LIKE N'%'+@SearchValue+N'%' OR Role LIKE N'%'+@SearchValue+N'%')
        ORDER BY
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN Id END ASC,
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN Id END DESC,
            CASE WHEN @SortColumn=N'FullName' AND @SortDirection=N'ASC' THEN FullName END ASC,
            CASE WHEN @SortColumn=N'FullName' AND @SortDirection=N'DESC' THEN FullName END DESC,
            CASE WHEN @SortColumn=N'Username' AND @SortDirection=N'ASC' THEN Username END ASC,
            CASE WHEN @SortColumn=N'Username' AND @SortDirection=N'DESC' THEN Username END DESC,
            Id ASC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'User records loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_APPUSER_AUTH
    @Username NVARCHAR(120),@PasswordHash VARBINARY(32),
    @ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @Username=NULLIF(LTRIM(RTRIM(@Username)),N'');
    IF @Username IS NULL OR @PasswordHash IS NULL
    BEGIN
        SET @ResultJson=NULL;SET @Message=N'Username and password are required.';SET @IsSucceeded=0;
        RETURN;
    END;

    SET @ResultJson=(SELECT Id AS id,Username AS username,FullName AS fullName,Role AS role
        FROM dbo.AppUser
        WHERE Username=@Username AND PasswordHash=@PasswordHash AND Status=N'Active' AND IsDeleted=0
        FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Login succeeded.' ELSE N'Invalid username or password.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_APPUSER_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT Id AS id,Username AS username,FullName AS fullName,Phone AS phone,Role AS role,Status AS status,CreatedAt AS createdAt,UpdatedAt AS updatedAt
        FROM dbo.AppUser WHERE Id=@Id AND IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'User record loaded.' ELSE N'User record was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_APPUSER_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50961,N'Payload must be valid JSON.',1;
        DECLARE @Username NVARCHAR(120),@FullName NVARCHAR(160),@Password NVARCHAR(256),@Phone NVARCHAR(25),@Role NVARCHAR(30),@Status NVARCHAR(12);
        SELECT @Username=NULLIF(LTRIM(RTRIM(Username)),N''),@FullName=NULLIF(LTRIM(RTRIM(FullName)),N''),@Password=Password,
            @Phone=NULLIF(LTRIM(RTRIM(Phone)),N''),@Role=Role,@Status=Status
        FROM OPENJSON(@PayloadJson) WITH(Username NVARCHAR(120) '$.username',FullName NVARCHAR(160) '$.fullName',
            Password NVARCHAR(256) '$.password',Phone NVARCHAR(25) '$.phone',Role NVARCHAR(30) '$.role',Status NVARCHAR(12) '$.status');
        IF @Username IS NULL OR @FullName IS NULL OR NULLIF(LTRIM(RTRIM(@Password)),N'') IS NULL THROW 50962,N'Username, full name and password are required.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE Name=@Role AND IsActive=1 AND IsDeleted=0) THROW 50963,N'Select a valid active role.',1;
        IF @Status NOT IN(N'Active',N'Inactive') THROW 50964,N'Select a valid status.',1;
        BEGIN TRANSACTION;
        INSERT dbo.AppUser(Username,FullName,PasswordHash,Phone,Role,Status,CreatedBy)
        VALUES(@Username,@FullName,HASHBYTES(N'SHA2_256',CONVERT(VARBINARY(MAX),CONVERT(NVARCHAR(MAX),@Password))),@Phone,@Role,@Status,@ActorId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@ActorId,N'AppUser',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @Username AS username,@FullName AS fullName,@Role AS role,@Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;SET @Message=N'User record created.';SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with this username already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_APPUSER_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50971,N'Payload must be valid JSON.',1;
        DECLARE @Username NVARCHAR(120),@FullName NVARCHAR(160),@Password NVARCHAR(256),@Phone NVARCHAR(25),@Role NVARCHAR(30),@Status NVARCHAR(12);
        SELECT @Username=NULLIF(LTRIM(RTRIM(Username)),N''),@FullName=NULLIF(LTRIM(RTRIM(FullName)),N''),@Password=NULLIF(Password,N''),
            @Phone=NULLIF(LTRIM(RTRIM(Phone)),N''),@Role=Role,@Status=Status
        FROM OPENJSON(@PayloadJson) WITH(Username NVARCHAR(120) '$.username',FullName NVARCHAR(160) '$.fullName',
            Password NVARCHAR(256) '$.password',Phone NVARCHAR(25) '$.phone',Role NVARCHAR(30) '$.role',Status NVARCHAR(12) '$.status');
        IF @Username IS NULL OR @FullName IS NULL THROW 50972,N'Username and full name are required.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE Name=@Role AND IsActive=1 AND IsDeleted=0) THROW 50973,N'Select a valid active role.',1;
        IF @Status NOT IN(N'Active',N'Inactive') THROW 50974,N'Select a valid status.',1;
        BEGIN TRANSACTION;
        DECLARE @CurrentRole NVARCHAR(80),@ActiveAdminUsers INT;
        SELECT @CurrentRole=Role FROM dbo.AppUser WHERE Id=@Id AND IsDeleted=0;
        IF @CurrentRole IN(N'Owner',N'Admin') AND (@Status<>N'Active' OR @Role NOT IN(N'Owner',N'Admin'))
        BEGIN
            SELECT @ActiveAdminUsers=COUNT_BIG(1) FROM dbo.AppUser WHERE IsDeleted=0 AND Status=N'Active' AND (Role IN(N'Owner',N'Admin') OR Role IN(SELECT Name FROM dbo.RoleDefinition WHERE IsAdmin=1));
            IF @ActiveAdminUsers<=1 THROW 50976,N'The last active Admin user cannot be deactivated or changed.',1;
        END
        UPDATE dbo.AppUser
        SET Username=@Username,FullName=@FullName,
            PasswordHash=CASE WHEN @Password IS NULL THEN PasswordHash ELSE HASHBYTES(N'SHA2_256',CONVERT(VARBINARY(MAX),CONVERT(NVARCHAR(MAX),@Password))) END,
            Phone=@Phone,Role=@Role,Status=@Status,UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@ActorId,N'AppUser',CONVERT(NVARCHAR(120),@Id),N'Update',(SELECT @Username AS username,@FullName AS fullName,@Role AS role,@Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;SET @Message=CASE WHEN @IsSucceeded=1 THEN N'User record updated.' ELSE N'User record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with this username already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_APPUSER_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @Role NVARCHAR(80),@ActiveAdminUsers INT;
        SELECT @Role=Role FROM dbo.AppUser WHERE Id=@Id AND IsDeleted=0;
        IF @Role IN(N'Owner',N'Admin')
        BEGIN
            SELECT @ActiveAdminUsers=COUNT_BIG(1) FROM dbo.AppUser WHERE IsDeleted=0 AND Status=N'Active' AND (Role IN(N'Owner',N'Admin') OR Role IN(SELECT Name FROM dbo.RoleDefinition WHERE IsAdmin=1));
            IF @ActiveAdminUsers<=1 THROW 50975,N'The last active Admin user cannot be archived.',1;
        END
        UPDATE dbo.AppUser SET IsDeleted=1,Status=N'Inactive',UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@DeletedBy,N'AppUser',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_APPUSER_DELETE"}');
        COMMIT TRANSACTION;SET @Message=CASE WHEN @IsSucceeded=1 THEN N'User record archived.' ELSE N'User record was not found.' END;
    END TRY
    BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION;SET @IsSucceeded=0;SET @Message=ERROR_MESSAGE();END CATCH
END;
GO
