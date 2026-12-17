CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_LIST
    @SearchValue NVARCHAR(160) = NULL,
    @SortColumn NVARCHAR(30) = N'Name',
    @SortDirection NVARCHAR(4) = N'ASC',
    @PageSize INT = 10,
    @PageNo INT = 1,
    @TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,
    @IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize = CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo = CASE WHEN @PageNo > 0 THEN @PageNo ELSE 1 END;
    SET @SortColumn = CASE WHEN @SortColumn IN (N'Id',N'Code',N'Name',N'Category',N'Unit',N'PurchaseRate',N'MinimumStock',N'Status') THEN @SortColumn ELSE N'Name' END;
    SET @SortDirection = CASE WHEN UPPER(@SortDirection) = N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue = NULLIF(LTRIM(RTRIM(@SearchValue)), N'');

    SELECT @TotalRecord = COUNT_BIG(1)
    FROM dbo.RawMaterial
    WHERE IsDeleted = 0 AND (@SearchValue IS NULL OR Code LIKE N'%' + @SearchValue + N'%' OR Name LIKE N'%' + @SearchValue + N'%' OR Category LIKE N'%' + @SearchValue + N'%');

    SELECT rm.Id, rm.Code, rm.Name, COALESCE(c.Name,rm.Category) AS Category, rm.CategoryId, rm.SubcategoryId,
        sc.Name AS Subcategory, rm.Unit, rm.PurchaseRate, rm.GstPercent, rm.Hsn, rm.MinimumStock, rm.OpeningStock,
        COALESCE(s.Name,rm.PreferredSupplier) AS PreferredSupplier, rm.PreferredSupplierId,
        rm.StorageLocation, rm.Status, rm.CreatedAt, rm.UpdatedAt
    FROM dbo.RawMaterial AS rm
    LEFT JOIN dbo.RawMaterialCategory AS c ON c.Id=rm.CategoryId
    LEFT JOIN dbo.RawMaterialSubcategory AS sc ON sc.Id=rm.SubcategoryId AND sc.CategoryId=rm.CategoryId
    LEFT JOIN dbo.Supplier AS s ON s.Id=rm.PreferredSupplierId
    WHERE rm.IsDeleted = 0 AND (@SearchValue IS NULL OR rm.Code LIKE N'%' + @SearchValue + N'%' OR rm.Name LIKE N'%' + @SearchValue + N'%' OR COALESCE(c.Name,rm.Category) LIKE N'%' + @SearchValue + N'%')
    ORDER BY
        CASE WHEN @SortColumn = N'Id' AND @SortDirection = N'ASC' THEN rm.Id END ASC,
        CASE WHEN @SortColumn = N'Id' AND @SortDirection = N'DESC' THEN rm.Id END DESC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'ASC' THEN rm.Code END ASC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'DESC' THEN rm.Code END DESC,
        CASE WHEN @SortColumn = N'Name' AND @SortDirection = N'ASC' THEN rm.Name END ASC,
        CASE WHEN @SortColumn = N'Name' AND @SortDirection = N'DESC' THEN rm.Name END DESC,
        CASE WHEN @SortColumn = N'Category' AND @SortDirection = N'ASC' THEN COALESCE(c.Name,rm.Category) END ASC,
        CASE WHEN @SortColumn = N'Category' AND @SortDirection = N'DESC' THEN COALESCE(c.Name,rm.Category) END DESC,
        CASE WHEN @SortColumn = N'Unit' AND @SortDirection = N'ASC' THEN rm.Unit END ASC,
        CASE WHEN @SortColumn = N'Unit' AND @SortDirection = N'DESC' THEN rm.Unit END DESC,
        CASE WHEN @SortColumn = N'PurchaseRate' AND @SortDirection = N'ASC' THEN rm.PurchaseRate END ASC,
        CASE WHEN @SortColumn = N'PurchaseRate' AND @SortDirection = N'DESC' THEN rm.PurchaseRate END DESC,
        CASE WHEN @SortColumn = N'MinimumStock' AND @SortDirection = N'ASC' THEN rm.MinimumStock END ASC,
        CASE WHEN @SortColumn = N'MinimumStock' AND @SortDirection = N'DESC' THEN rm.MinimumStock END DESC,
        CASE WHEN @SortColumn = N'Status' AND @SortDirection = N'ASC' THEN rm.Status END ASC,
        CASE WHEN @SortColumn = N'Status' AND @SortDirection = N'DESC' THEN rm.Status END DESC,
        rm.        rm.Id ASC
    OFFSET (@PageNo - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;

    SET @Message = N'Raw materials loaded.';
    SET @IsSucceeded = 1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_GETBYID
    @Id BIGINT,
    @Message NVARCHAR(4000) OUTPUT,
    @IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT rm.Id, rm.Code, rm.Name, COALESCE(c.Name,rm.Category) AS Category, rm.CategoryId, rm.SubcategoryId,
        sc.Name AS Subcategory, rm.Unit, rm.PurchaseRate, rm.GstPercent, rm.Hsn, rm.MinimumStock, rm.OpeningStock,
        COALESCE(s.Name,rm.PreferredSupplier) AS PreferredSupplier, rm.PreferredSupplierId,
        rm.StorageLocation, rm.Status, rm.CreatedAt, rm.UpdatedAt
    FROM dbo.RawMaterial AS rm
    LEFT JOIN dbo.RawMaterialCategory AS c ON c.Id=rm.CategoryId
    LEFT JOIN dbo.RawMaterialSubcategory AS sc ON sc.Id=rm.SubcategoryId AND sc.CategoryId=rm.CategoryId
    LEFT JOIN dbo.Supplier AS s ON s.Id=rm.PreferredSupplierId
    WHERE rm.Id = @Id AND rm.IsDeleted = 0;
    SET @IsSucceeded = CASE WHEN @@ROWCOUNT = 1 THEN 1 ELSE 0 END;
    SET @Message = CASE WHEN @IsSucceeded = 1 THEN N'Raw material loaded.' ELSE N'Raw material was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_INSERT
    @Code NVARCHAR(50), @Name NVARCHAR(160), @Category NVARCHAR(40), @Unit NVARCHAR(20),
    @PurchaseRate DECIMAL(18,4), @GstPercent DECIMAL(5,2), @Hsn NVARCHAR(20),
    @MinimumStock DECIMAL(18,3), @OpeningStock DECIMAL(18,3), @PreferredSupplier NVARCHAR(160),
    @StorageLocation NVARCHAR(120), @Status NVARCHAR(12), @CreatedBy BIGINT,
    @CategoryId BIGINT=NULL, @SubcategoryId BIGINT=NULL, @PreferredSupplierId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT, @Message NVARCHAR(4000) OUTPUT, @IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @ResolvedCategoryId BIGINT=@CategoryId,
                @ResolvedCategory NVARCHAR(40),
                @ResolvedSupplierName NVARCHAR(160);
        IF @ResolvedCategoryId IS NULL
            SELECT @ResolvedCategoryId=Id FROM dbo.RawMaterialCategory
            WHERE Name=LTRIM(RTRIM(@Category)) AND IsDeleted=0 AND Status=N'Active';
        SELECT @ResolvedCategory=Name FROM dbo.RawMaterialCategory
        WHERE Id=@ResolvedCategoryId AND IsDeleted=0 AND Status=N'Active';
        IF @ResolvedCategoryId IS NULL OR @ResolvedCategory IS NULL
            THROW 50101,N'Select an active raw material category.',1;
        IF @SubcategoryId IS NOT NULL AND NOT EXISTS
            (SELECT 1 FROM dbo.RawMaterialSubcategory WHERE Id=@SubcategoryId AND CategoryId=@ResolvedCategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 50102,N'Select an active subcategory under the selected category.',1;
        IF @PreferredSupplierId IS NOT NULL
        BEGIN
            SELECT @ResolvedSupplierName=Name FROM dbo.Supplier
            WHERE Id=@PreferredSupplierId AND IsDeleted=0 AND Status=N'Active';
            IF @ResolvedSupplierName IS NULL THROW 50103,N'Select an active supplier.',1;
        END;
        INSERT dbo.RawMaterial (Code,Name,Category,CategoryId,SubcategoryId,Unit,PurchaseRate,GstPercent,Hsn,MinimumStock,OpeningStock,PreferredSupplier,PreferredSupplierId,StorageLocation,Status,CreatedBy)
        VALUES (LTRIM(RTRIM(@Code)),LTRIM(RTRIM(@Name)),@ResolvedCategory,@ResolvedCategoryId,@SubcategoryId,@Unit,@PurchaseRate,@GstPercent,NULLIF(@Hsn,N''),@MinimumStock,@OpeningStock,COALESCE(@ResolvedSupplierName,NULLIF(LTRIM(RTRIM(@PreferredSupplier)),N'')),@PreferredSupplierId,NULLIF(@StorageLocation,N''),@Status,@CreatedBy);
        SET @ReturnId = CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@CreatedBy,N'RawMaterial',CONVERT(NVARCHAR(120),@ReturnId),N'Create',N'{"source":"USP_RAWMATERIAL_INSERT"}');
        COMMIT TRANSACTION;
        SET @Message=N'Raw material created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN (2601,2627) THEN N'A raw material with this code already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_UPDATE
    @Id BIGINT, @Code NVARCHAR(50), @Name NVARCHAR(160), @Category NVARCHAR(40), @Unit NVARCHAR(20),
    @PurchaseRate DECIMAL(18,4), @GstPercent DECIMAL(5,2), @Hsn NVARCHAR(20),
    @MinimumStock DECIMAL(18,3), @OpeningStock DECIMAL(18,3), @PreferredSupplier NVARCHAR(160),
    @StorageLocation NVARCHAR(120), @Status NVARCHAR(12), @UpdatedBy BIGINT,
    @CategoryId BIGINT=NULL, @SubcategoryId BIGINT=NULL, @PreferredSupplierId BIGINT=NULL,
    @Message NVARCHAR(4000) OUTPUT, @IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @ResolvedCategoryId BIGINT=@CategoryId,
                @ResolvedCategory NVARCHAR(40),
                @ResolvedSupplierName NVARCHAR(160);
        IF @ResolvedCategoryId IS NULL
            SELECT @ResolvedCategoryId=Id FROM dbo.RawMaterialCategory
            WHERE Name=LTRIM(RTRIM(@Category)) AND IsDeleted=0 AND Status=N'Active';
        SELECT @ResolvedCategory=Name FROM dbo.RawMaterialCategory
        WHERE Id=@ResolvedCategoryId AND IsDeleted=0 AND Status=N'Active';
        IF @ResolvedCategoryId IS NULL OR @ResolvedCategory IS NULL
            THROW 50101,N'Select an active raw material category.',1;
        IF @SubcategoryId IS NOT NULL AND NOT EXISTS
            (SELECT 1 FROM dbo.RawMaterialSubcategory WHERE Id=@SubcategoryId AND CategoryId=@ResolvedCategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 50102,N'Select an active subcategory under the selected category.',1;
        IF @PreferredSupplierId IS NOT NULL
        BEGIN
            SELECT @ResolvedSupplierName=Name FROM dbo.Supplier
            WHERE Id=@PreferredSupplierId AND IsDeleted=0
              AND (Status=N'Active' OR EXISTS
                  (SELECT 1 FROM dbo.RawMaterial WHERE Id=@Id AND PreferredSupplierId=@PreferredSupplierId));
            IF @ResolvedSupplierName IS NULL THROW 50103,N'Select an active supplier.',1;
        END;
        IF EXISTS(SELECT 1 FROM dbo.RawMaterial WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id AND IsDeleted=0)
        BEGIN
        IF OBJECT_ID(N'dbo.RawMaterialMovement',N'U') IS NOT NULL
           AND EXISTS(SELECT 1 FROM dbo.RawMaterialMovement WHERE MaterialId=@Id)
           AND EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE Id=@Id AND OpeningStock<>@OpeningStock)
            THROW 50110,N'Opening stock cannot be changed after movements exist. Post a stock adjustment instead.',1;
        END
        UPDATE dbo.RawMaterial SET Code=LTRIM(RTRIM(@Code)),Name=LTRIM(RTRIM(@Name)),Category=@ResolvedCategory,
            CategoryId=@ResolvedCategoryId,SubcategoryId=@SubcategoryId,Unit=@Unit,
            PurchaseRate=@PurchaseRate,GstPercent=@GstPercent,Hsn=NULLIF(@Hsn,N''),MinimumStock=@MinimumStock,OpeningStock=@OpeningStock,
            PreferredSupplier=COALESCE(@ResolvedSupplierName,NULLIF(LTRIM(RTRIM(@PreferredSupplier)),N'')),PreferredSupplierId=@PreferredSupplierId,
            StorageLocation=NULLIF(@StorageLocation,N''),Status=@Status,
            UpdatedBy=@UpdatedBy,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1
            INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@UpdatedBy,N'RawMaterial',CONVERT(NVARCHAR(120),@Id),N'Update',N'{"source":"USP_RAWMATERIAL_UPDATE"}');
        COMMIT TRANSACTION;
        SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material updated.' ELSE N'Raw material was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @IsSucceeded=0; SET @Message=CASE WHEN ERROR_NUMBER() IN (2601,2627) THEN N'A raw material with this code already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_DELETE
    @Id BIGINT, @DeletedBy BIGINT, @Message NVARCHAR(4000) OUTPUT, @IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.RawMaterial SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1
            INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@DeletedBy,N'RawMaterial',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_RAWMATERIAL_DELETE"}');
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        SET @IsSucceeded=0;
        SET @Message=ERROR_MESSAGE();
    END CATCH
    IF @IsSucceeded=1 SET @Message=N'Raw material archived.';
    ELSE IF @Message IS NULL SET @Message=N'Raw material was not found.';
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_SUPPLIER_OPTIONS
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id,Name,Status
    FROM dbo.Supplier
    WHERE IsDeleted=0
    ORDER BY CASE WHEN Status=N'Active' THEN 0 ELSE 1 END,Name,Id;
END;
GO
