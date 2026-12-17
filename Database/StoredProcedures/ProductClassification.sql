CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALCATEGORY_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'Name',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'Name',N'Status') THEN @SortColumn ELSE N'Name' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.RawMaterialCategory
    WHERE IsDeleted=0 AND (@SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT Id AS id,Name AS name,Status AS status,CreatedAt AS createdAt,UpdatedAt AS updatedAt
        FROM dbo.RawMaterialCategory WHERE IsDeleted=0 AND (@SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%')
        ORDER BY CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN Id END,
                 CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN Id END DESC,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'ASC' THEN Name END,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'DESC' THEN Name END DESC,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'ASC' THEN Status END,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'DESC' THEN Status END DESC,
                 Id OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Raw material categories loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALCATEGORY_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT Id AS id,Name AS name,Status AS status,CreatedAt AS createdAt,UpdatedAt AS updatedAt
        FROM dbo.RawMaterialCategory WHERE Id=@Id AND IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material category loaded.' ELSE N'Raw material category was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALCATEGORY_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @Name NVARCHAR(40)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51010,N'Category name and a valid status are required.',1;
        BEGIN TRANSACTION;
        INSERT dbo.RawMaterialCategory(Name,Status,CreatedBy) VALUES(@Name,@Status,@ActorId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@ActorId,N'RawMaterialCategory',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT; SET @Message=N'Raw material category created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A raw material category with this name already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALCATEGORY_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @Name NVARCHAR(40)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51010,N'Category name and a valid status are required.',1;
        BEGIN TRANSACTION;
        IF @Status=N'Inactive' AND
           (EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE CategoryId=@Id)
            OR EXISTS(SELECT 1 FROM dbo.RawMaterialSubcategory WHERE CategoryId=@Id AND IsDeleted=0))
            THROW 51011,N'A category in use cannot be made inactive.',1;
        UPDATE dbo.RawMaterialCategory SET Name=@Name,Status=@Status,UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1
        BEGIN
            UPDATE dbo.RawMaterial SET Category=@Name WHERE CategoryId=@Id AND Category<>@Name;
            INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@ActorId,N'RawMaterialCategory',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        END;
        SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material category updated.' ELSE N'Raw material category was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A raw material category with this name already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALCATEGORY_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE CategoryId=@Id)
           OR EXISTS(SELECT 1 FROM dbo.RawMaterialSubcategory WHERE CategoryId=@Id)
            THROW 51012,N'A category with materials or subcategories cannot be archived.',1;
        UPDATE dbo.RawMaterialCategory SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@DeletedBy,N'RawMaterialCategory',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_RAWMATERIALCATEGORY_DELETE"}');
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material category archived.' ELSE N'Raw material category was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALSUBCATEGORY_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'Name',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'Name',N'CategoryName',N'Status') THEN @SortColumn ELSE N'Name' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.RawMaterialSubcategory AS s
    JOIN dbo.RawMaterialCategory AS c ON c.Id=s.CategoryId
    WHERE s.IsDeleted=0 AND (@SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR c.Name LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT s.Id AS id,s.CategoryId AS categoryId,c.Name AS categoryName,s.Name AS name,s.Status AS status,
            s.CreatedAt AS createdAt,s.UpdatedAt AS updatedAt
        FROM dbo.RawMaterialSubcategory AS s JOIN dbo.RawMaterialCategory AS c ON c.Id=s.CategoryId
        WHERE s.IsDeleted=0 AND (@SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR c.Name LIKE N'%'+@SearchValue+N'%')
        ORDER BY CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN s.Id END,
                 CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN s.Id END DESC,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'ASC' THEN s.Name END,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'DESC' THEN s.Name END DESC,
                 CASE WHEN @SortColumn=N'CategoryName' AND @SortDirection=N'ASC' THEN c.Name END,
                 CASE WHEN @SortColumn=N'CategoryName' AND @SortDirection=N'DESC' THEN c.Name END DESC,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'ASC' THEN s.Status END,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'DESC' THEN s.Status END DESC,
                 s.Id OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Raw material subcategories loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALSUBCATEGORY_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT s.Id AS id,s.CategoryId AS categoryId,c.Name AS categoryName,s.Name AS name,s.Status AS status,
            s.CreatedAt AS createdAt,s.UpdatedAt AS updatedAt
        FROM dbo.RawMaterialSubcategory AS s JOIN dbo.RawMaterialCategory AS c ON c.Id=s.CategoryId
        WHERE s.Id=@Id AND s.IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material subcategory loaded.' ELSE N'Raw material subcategory was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALSUBCATEGORY_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @CategoryId BIGINT=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.categoryId')),
                @Name NVARCHAR(100)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR @CategoryId IS NULL OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51013,N'Category, subcategory name, and a valid status are required.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.RawMaterialCategory WHERE Id=@CategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 51014,N'Select an active raw material category.',1;
        BEGIN TRANSACTION;
        INSERT dbo.RawMaterialSubcategory(CategoryId,Name,Status,CreatedBy) VALUES(@CategoryId,@Name,@Status,@ActorId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@ActorId,N'RawMaterialSubcategory',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT; SET @Message=N'Raw material subcategory created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'This subcategory already exists under the selected category.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALSUBCATEGORY_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @CategoryId BIGINT=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.categoryId')),
                @Name NVARCHAR(100)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR @CategoryId IS NULL OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51013,N'Category, subcategory name, and a valid status are required.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.RawMaterialCategory WHERE Id=@CategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 51014,N'Select an active raw material category.',1;
        BEGIN TRANSACTION;
        IF @Status=N'Inactive' AND EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE SubcategoryId=@Id)
            THROW 51015,N'A subcategory in use cannot be made inactive.',1;
        UPDATE dbo.RawMaterialSubcategory SET CategoryId=@CategoryId,Name=@Name,Status=@Status,UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@ActorId,N'RawMaterialSubcategory',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material subcategory updated.' ELSE N'Raw material subcategory was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'This subcategory already exists under the selected category.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALSUBCATEGORY_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE SubcategoryId=@Id)
            THROW 51016,N'A subcategory assigned to raw materials cannot be archived.',1;
        UPDATE dbo.RawMaterialSubcategory SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@DeletedBy,N'RawMaterialSubcategory',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_RAWMATERIALSUBCATEGORY_DELETE"}');
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material subcategory archived.' ELSE N'Raw material subcategory was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTCATEGORY_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'Name',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'Name',N'Status') THEN @SortColumn ELSE N'Name' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.FinalProductCategory
    WHERE IsDeleted=0 AND (@SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT Id AS id,Name AS name,Status AS status,CreatedAt AS createdAt,UpdatedAt AS updatedAt
        FROM dbo.FinalProductCategory WHERE IsDeleted=0 AND (@SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%')
        ORDER BY CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN Id END,
                 CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN Id END DESC,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'ASC' THEN Name END,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'DESC' THEN Name END DESC,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'ASC' THEN Status END,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'DESC' THEN Status END DESC,
                 Id OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Final product categories loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTCATEGORY_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT Id AS id,Name AS name,Status AS status,CreatedAt AS createdAt,UpdatedAt AS updatedAt
        FROM dbo.FinalProductCategory WHERE Id=@Id AND IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Final product category loaded.' ELSE N'Final product category was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTCATEGORY_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @Name NVARCHAR(50)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51020,N'Category name and a valid status are required.',1;
        BEGIN TRANSACTION;
        INSERT dbo.FinalProductCategory(Name,Status,CreatedBy) VALUES(@Name,@Status,@ActorId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@ActorId,N'FinalProductCategory',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT; SET @Message=N'Final product category created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A final product category with this name already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTCATEGORY_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @Name NVARCHAR(50)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51020,N'Category name and a valid status are required.',1;
        BEGIN TRANSACTION;
        IF @Status=N'Inactive' AND
           (EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE CategoryId=@Id)
            OR EXISTS(SELECT 1 FROM dbo.FinalProductSubcategory WHERE CategoryId=@Id AND IsDeleted=0))
            THROW 51021,N'A category in use cannot be made inactive.',1;
        UPDATE dbo.FinalProductCategory SET Name=@Name,Status=@Status,UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1
        BEGIN
            UPDATE dbo.FinishedProduct SET Category=@Name WHERE CategoryId=@Id AND Category<>@Name;
            INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@ActorId,N'FinalProductCategory',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        END;
        SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Final product category updated.' ELSE N'Final product category was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A final product category with this name already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTCATEGORY_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE CategoryId=@Id)
           OR EXISTS(SELECT 1 FROM dbo.FinalProductSubcategory WHERE CategoryId=@Id)
            THROW 51022,N'A category with products or subcategories cannot be archived.',1;
        UPDATE dbo.FinalProductCategory SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@DeletedBy,N'FinalProductCategory',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_FINALPRODUCTCATEGORY_DELETE"}');
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Final product category archived.' ELSE N'Final product category was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTSUBCATEGORY_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'Name',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'Name',N'CategoryName',N'Status') THEN @SortColumn ELSE N'Name' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.FinalProductSubcategory AS s
    JOIN dbo.FinalProductCategory AS c ON c.Id=s.CategoryId
    WHERE s.IsDeleted=0 AND (@SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR c.Name LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT s.Id AS id,s.CategoryId AS categoryId,c.Name AS categoryName,s.Name AS name,s.Status AS status,
            s.CreatedAt AS createdAt,s.UpdatedAt AS updatedAt
        FROM dbo.FinalProductSubcategory AS s JOIN dbo.FinalProductCategory AS c ON c.Id=s.CategoryId
        WHERE s.IsDeleted=0 AND (@SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR c.Name LIKE N'%'+@SearchValue+N'%')
        ORDER BY CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN s.Id END,
                 CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN s.Id END DESC,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'ASC' THEN s.Name END,
                 CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'DESC' THEN s.Name END DESC,
                 CASE WHEN @SortColumn=N'CategoryName' AND @SortDirection=N'ASC' THEN c.Name END,
                 CASE WHEN @SortColumn=N'CategoryName' AND @SortDirection=N'DESC' THEN c.Name END DESC,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'ASC' THEN s.Status END,
                 CASE WHEN @SortColumn=N'Status' AND @SortDirection=N'DESC' THEN s.Status END DESC,
                 s.Id OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Final product subcategories loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTSUBCATEGORY_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT s.Id AS id,s.CategoryId AS categoryId,c.Name AS categoryName,s.Name AS name,s.Status AS status,
            s.CreatedAt AS createdAt,s.UpdatedAt AS updatedAt
        FROM dbo.FinalProductSubcategory AS s JOIN dbo.FinalProductCategory AS c ON c.Id=s.CategoryId
        WHERE s.Id=@Id AND s.IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Final product subcategory loaded.' ELSE N'Final product subcategory was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTSUBCATEGORY_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @CategoryId BIGINT=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.categoryId')),
                @Name NVARCHAR(100)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR @CategoryId IS NULL OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51023,N'Category, subcategory name, and a valid status are required.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.FinalProductCategory WHERE Id=@CategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 51024,N'Select an active final product category.',1;
        BEGIN TRANSACTION;
        INSERT dbo.FinalProductSubcategory(CategoryId,Name,Status,CreatedBy) VALUES(@CategoryId,@Name,@Status,@ActorId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@ActorId,N'FinalProductSubcategory',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT; SET @Message=N'Final product subcategory created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'This subcategory already exists under the selected category.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTSUBCATEGORY_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        DECLARE @CategoryId BIGINT=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.categoryId')),
                @Name NVARCHAR(100)=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.name'))),
                @Status NVARCHAR(12)=COALESCE(NULLIF(JSON_VALUE(@PayloadJson,N'$.status'),N''),N'Active');
        IF ISJSON(@PayloadJson)<>1 OR @CategoryId IS NULL OR NULLIF(@Name,N'') IS NULL OR @Status NOT IN(N'Active',N'Inactive')
            THROW 51023,N'Category, subcategory name, and a valid status are required.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.FinalProductCategory WHERE Id=@CategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 51024,N'Select an active final product category.',1;
        BEGIN TRANSACTION;
        IF @Status=N'Inactive' AND EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE SubcategoryId=@Id)
            THROW 51025,N'A subcategory in use cannot be made inactive.',1;
        UPDATE dbo.FinalProductSubcategory SET CategoryId=@CategoryId,Name=@Name,Status=@Status,UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@ActorId,N'FinalProductSubcategory',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Final product subcategory updated.' ELSE N'Final product subcategory was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'This subcategory already exists under the selected category.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINALPRODUCTSUBCATEGORY_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE SubcategoryId=@Id)
            THROW 51026,N'A subcategory assigned to final products cannot be archived.',1;
        UPDATE dbo.FinalProductSubcategory SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@DeletedBy,N'FinalProductSubcategory',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_FINALPRODUCTSUBCATEGORY_DELETE"}');
        COMMIT; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Final product subcategory archived.' ELSE N'Final product subcategory was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
