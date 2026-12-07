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

    SELECT Id, Code, Name, Category, Unit, PurchaseRate, GstPercent, Hsn, MinimumStock, OpeningStock, PreferredSupplier, StorageLocation, Status, CreatedAt, UpdatedAt
    FROM dbo.RawMaterial
    WHERE IsDeleted = 0 AND (@SearchValue IS NULL OR Code LIKE N'%' + @SearchValue + N'%' OR Name LIKE N'%' + @SearchValue + N'%' OR Category LIKE N'%' + @SearchValue + N'%')
    ORDER BY
        CASE WHEN @SortColumn = N'Id' AND @SortDirection = N'ASC' THEN Id END ASC,
        CASE WHEN @SortColumn = N'Id' AND @SortDirection = N'DESC' THEN Id END DESC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'ASC' THEN Code END ASC,
        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'DESC' THEN Code END DESC,
        CASE WHEN @SortColumn = N'Name' AND @SortDirection = N'ASC' THEN Name END ASC,
        CASE WHEN @SortColumn = N'Name' AND @SortDirection = N'DESC' THEN Name END DESC,
        CASE WHEN @SortColumn = N'Category' AND @SortDirection = N'ASC' THEN Category END ASC,
        CASE WHEN @SortColumn = N'Category' AND @SortDirection = N'DESC' THEN Category END DESC,
        CASE WHEN @SortColumn = N'Unit' AND @SortDirection = N'ASC' THEN Unit END ASC,
        CASE WHEN @SortColumn = N'Unit' AND @SortDirection = N'DESC' THEN Unit END DESC,
        CASE WHEN @SortColumn = N'PurchaseRate' AND @SortDirection = N'ASC' THEN PurchaseRate END ASC,
        CASE WHEN @SortColumn = N'PurchaseRate' AND @SortDirection = N'DESC' THEN PurchaseRate END DESC,
        CASE WHEN @SortColumn = N'MinimumStock' AND @SortDirection = N'ASC' THEN MinimumStock END ASC,
        CASE WHEN @SortColumn = N'MinimumStock' AND @SortDirection = N'DESC' THEN MinimumStock END DESC,
        CASE WHEN @SortColumn = N'Status' AND @SortDirection = N'ASC' THEN Status END ASC,
        CASE WHEN @SortColumn = N'Status' AND @SortDirection = N'DESC' THEN Status END DESC,
        Id ASC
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
    SELECT Id, Code, Name, Category, Unit, PurchaseRate, GstPercent, Hsn, MinimumStock, OpeningStock, PreferredSupplier, StorageLocation, Status, CreatedAt, UpdatedAt
    FROM dbo.RawMaterial WHERE Id = @Id AND IsDeleted = 0;
    SET @IsSucceeded = CASE WHEN @@ROWCOUNT = 1 THEN 1 ELSE 0 END;
    SET @Message = CASE WHEN @IsSucceeded = 1 THEN N'Raw material loaded.' ELSE N'Raw material was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_INSERT
    @Code NVARCHAR(50), @Name NVARCHAR(160), @Category NVARCHAR(40), @Unit NVARCHAR(20),
    @PurchaseRate DECIMAL(18,4), @GstPercent DECIMAL(5,2), @Hsn NVARCHAR(20),
    @MinimumStock DECIMAL(18,3), @OpeningStock DECIMAL(18,3), @PreferredSupplier NVARCHAR(160),
    @StorageLocation NVARCHAR(120), @Status NVARCHAR(12), @CreatedBy BIGINT,
    @ReturnId BIGINT OUTPUT, @Message NVARCHAR(4000) OUTPUT, @IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT dbo.RawMaterial (Code,Name,Category,Unit,PurchaseRate,GstPercent,Hsn,MinimumStock,OpeningStock,PreferredSupplier,StorageLocation,Status,CreatedBy)
        VALUES (LTRIM(RTRIM(@Code)),LTRIM(RTRIM(@Name)),@Category,@Unit,@PurchaseRate,@GstPercent,NULLIF(@Hsn,N''),@MinimumStock,@OpeningStock,NULLIF(@PreferredSupplier,N''),NULLIF(@StorageLocation,N''),@Status,@CreatedBy);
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
    @Message NVARCHAR(4000) OUTPUT, @IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS(SELECT 1 FROM dbo.RawMaterial WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id AND IsDeleted=0)
        BEGIN
        IF OBJECT_ID(N'dbo.RawMaterialMovement',N'U') IS NOT NULL
           AND EXISTS(SELECT 1 FROM dbo.RawMaterialMovement WHERE MaterialId=@Id)
           AND EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE Id=@Id AND OpeningStock<>@OpeningStock)
            THROW 50110,N'Opening stock cannot be changed after movements exist. Post a stock adjustment instead.',1;
        END
        UPDATE dbo.RawMaterial SET Code=LTRIM(RTRIM(@Code)),Name=LTRIM(RTRIM(@Name)),Category=@Category,Unit=@Unit,
            PurchaseRate=@PurchaseRate,GstPercent=@GstPercent,Hsn=NULLIF(@Hsn,N''),MinimumStock=@MinimumStock,OpeningStock=@OpeningStock,
            PreferredSupplier=NULLIF(@PreferredSupplier,N''),StorageLocation=NULLIF(@StorageLocation,N''),Status=@Status,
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
