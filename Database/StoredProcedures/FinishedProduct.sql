CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDPRODUCT_LIST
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
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.FinishedProduct WHERE IsDeleted=0 AND (@SearchValue IS NULL OR [Name] LIKE N'%' + @SearchValue + N'%');
    SET @ResultJson=(SELECT p.Id AS id, p.[Code] AS code, p.[Name] AS name, p.[Category] AS category,
        p.CategoryId AS categoryId,p.SubcategoryId AS subcategoryId,s.Name AS subcategoryName,
        p.[Brand] AS brand, p.[Size] AS size, p.[Variant] AS variant, p.[Unit] AS unit, p.[Barcode] AS barcode, p.[Hsn] AS hsn, p.[GstPercent] AS gstPercent, p.[StandardPrice] AS standardPrice, p.[DealerPrice] AS dealerPrice, p.[DistributorPrice] AS distributorPrice, p.[RetailPrice] AS retailPrice, p.[MinimumStock] AS minimumStock, p.[OpeningStock] AS openingStock, p.[PackConfiguration] AS packConfiguration, p.[ImageUrl] AS imageUrl, p.[Status] AS status, p.CreatedAt AS createdAt, p.UpdatedAt AS updatedAt FROM dbo.FinishedProduct AS p
        LEFT JOIN dbo.FinalProductSubcategory AS s ON s.Id=p.SubcategoryId AND s.CategoryId=p.CategoryId
        WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR p.[Name] LIKE N'%' + @SearchValue + N'%')
        ORDER BY
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN p.Id END ASC,
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN p.Id END DESC,
            CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'ASC' THEN p.[Name] END ASC,
            CASE WHEN @SortColumn=N'Name' AND @SortDirection=N'DESC' THEN p.[Name] END DESC,
            CASE WHEN @SortColumn=N'Code' AND @SortDirection=N'ASC' THEN p.[Code] END ASC,
            CASE WHEN @SortColumn=N'Code' AND @SortDirection=N'DESC' THEN p.[Code] END DESC,
            p.Id ASC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'FinishedProduct records loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDPRODUCT_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT p.Id AS id,p.[Code] AS code,p.[Name] AS name,p.[Category] AS category,
        p.CategoryId AS categoryId,p.SubcategoryId AS subcategoryId,s.Name AS subcategoryName,
        p.[Brand] AS brand,p.[Size] AS size,p.[Variant] AS variant,p.[Unit] AS unit,p.[Barcode] AS barcode,p.[Hsn] AS hsn,p.[GstPercent] AS gstPercent,p.[StandardPrice] AS standardPrice,p.[DealerPrice] AS dealerPrice,p.[DistributorPrice] AS distributorPrice,p.[RetailPrice] AS retailPrice,p.[MinimumStock] AS minimumStock,p.[OpeningStock] AS openingStock,p.[PackConfiguration] AS packConfiguration,p.[ImageUrl] AS imageUrl,p.[Status] AS status,p.CreatedAt AS createdAt,p.UpdatedAt AS updatedAt
        FROM dbo.FinishedProduct AS p LEFT JOIN dbo.FinalProductSubcategory AS s ON s.Id=p.SubcategoryId AND s.CategoryId=p.CategoryId
        WHERE p.Id=@Id AND p.IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'FinishedProduct record loaded.' ELSE N'FinishedProduct record was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDPRODUCT_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        DECLARE @CategoryId BIGINT,@SubcategoryId BIGINT,@Category NVARCHAR(50);
        SELECT @CategoryId=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.categoryId')),
               @SubcategoryId=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.subcategoryId'));
        IF @CategoryId IS NULL
            SELECT @CategoryId=Id FROM dbo.FinalProductCategory
            WHERE Name=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.category'))) AND IsDeleted=0 AND Status=N'Active';
        SELECT @Category=Name FROM dbo.FinalProductCategory
        WHERE Id=@CategoryId AND IsDeleted=0 AND Status=N'Active';
        IF @CategoryId IS NULL OR @Category IS NULL THROW 50401,N'Select an active final product category.',1;
        IF @SubcategoryId IS NOT NULL AND NOT EXISTS
            (SELECT 1 FROM dbo.FinalProductSubcategory WHERE Id=@SubcategoryId AND CategoryId=@CategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 50402,N'Select an active subcategory under the selected category.',1;
        INSERT dbo.FinishedProduct([Code],[Name],[Category],CategoryId,SubcategoryId,[Brand],[Size],[Variant],[Unit],[Barcode],[Hsn],[GstPercent],[StandardPrice],[DealerPrice],[DistributorPrice],[RetailPrice],[MinimumStock],[OpeningStock],[PackConfiguration],[ImageUrl],[Status],CreatedBy) SELECT j.[Code],j.[Name],@Category,@CategoryId,@SubcategoryId,j.[Brand],j.[Size],j.[Variant],j.[Unit],j.[Barcode],j.[Hsn],j.[GstPercent],j.[StandardPrice],j.[DealerPrice],j.[DistributorPrice],j.[RetailPrice],j.[MinimumStock],j.[OpeningStock],j.[PackConfiguration],j.[ImageUrl],j.[Status],@ActorId FROM OPENJSON(@PayloadJson) WITH([Code] NVARCHAR(50) '$.code',
            [Name] NVARCHAR(160) '$.name',
            [Category] NVARCHAR(50) '$.category',
            [CategoryId] BIGINT '$.categoryId',
            [SubcategoryId] BIGINT '$.subcategoryId',
            [Brand] NVARCHAR(100) '$.brand',
            [Size] NVARCHAR(50) '$.size',
            [Variant] NVARCHAR(100) '$.variant',
            [Unit] NVARCHAR(20) '$.unit',
            [Barcode] NVARCHAR(80) '$.barcode',
            [Hsn] NVARCHAR(20) '$.hsn',
            [GstPercent] DECIMAL(5,2) '$.gstPercent',
            [StandardPrice] DECIMAL(18,2) '$.standardPrice',
            [DealerPrice] DECIMAL(18,2) '$.dealerPrice',
            [DistributorPrice] DECIMAL(18,2) '$.distributorPrice',
            [RetailPrice] DECIMAL(18,2) '$.retailPrice',
            [MinimumStock] DECIMAL(18,3) '$.minimumStock',
            [OpeningStock] DECIMAL(18,3) '$.openingStock',
            [PackConfiguration] NVARCHAR(120) '$.packConfiguration',
            [ImageUrl] NVARCHAR(500) '$.imageUrl',
            [Status] NVARCHAR(12) '$.status') AS j;
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'FinishedProduct',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=N'FinishedProduct record created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDPRODUCT_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        DECLARE @CategoryId BIGINT,@SubcategoryId BIGINT,@Category NVARCHAR(50);
        SELECT @CategoryId=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.categoryId')),
               @SubcategoryId=TRY_CONVERT(BIGINT,JSON_VALUE(@PayloadJson,N'$.subcategoryId'));
        IF @CategoryId IS NULL
            SELECT @CategoryId=Id FROM dbo.FinalProductCategory
            WHERE Name=LTRIM(RTRIM(JSON_VALUE(@PayloadJson,N'$.category'))) AND IsDeleted=0 AND Status=N'Active';
        SELECT @Category=Name FROM dbo.FinalProductCategory
        WHERE Id=@CategoryId AND IsDeleted=0 AND Status=N'Active';
        IF @CategoryId IS NULL OR @Category IS NULL THROW 50401,N'Select an active final product category.',1;
        IF @SubcategoryId IS NOT NULL AND NOT EXISTS
            (SELECT 1 FROM dbo.FinalProductSubcategory WHERE Id=@SubcategoryId AND CategoryId=@CategoryId AND IsDeleted=0 AND Status=N'Active')
            THROW 50402,N'Select an active subcategory under the selected category.',1;
        UPDATE t SET [Code]=j.[Code],
            [Name]=j.[Name],
            [Category]=@Category,
            CategoryId=@CategoryId,
            SubcategoryId=@SubcategoryId,
            [Brand]=j.[Brand],
            [Size]=j.[Size],
            [Variant]=j.[Variant],
            [Unit]=j.[Unit],
            [Barcode]=j.[Barcode],
            [Hsn]=j.[Hsn],
            [GstPercent]=j.[GstPercent],
            [StandardPrice]=j.[StandardPrice],
            [DealerPrice]=j.[DealerPrice],
            [DistributorPrice]=j.[DistributorPrice],
            [RetailPrice]=j.[RetailPrice],
            [MinimumStock]=j.[MinimumStock],
            [OpeningStock]=j.[OpeningStock],
            [PackConfiguration]=j.[PackConfiguration],
            [ImageUrl]=j.[ImageUrl],
            [Status]=j.[Status],UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        FROM dbo.FinishedProduct AS t CROSS APPLY OPENJSON(@PayloadJson) WITH([Code] NVARCHAR(50) '$.code',
            [Name] NVARCHAR(160) '$.name',
            [Category] NVARCHAR(50) '$.category',
            [Brand] NVARCHAR(100) '$.brand',
            [Size] NVARCHAR(50) '$.size',
            [Variant] NVARCHAR(100) '$.variant',
            [Unit] NVARCHAR(20) '$.unit',
            [Barcode] NVARCHAR(80) '$.barcode',
            [Hsn] NVARCHAR(20) '$.hsn',
            [GstPercent] DECIMAL(5,2) '$.gstPercent',
            [StandardPrice] DECIMAL(18,2) '$.standardPrice',
            [DealerPrice] DECIMAL(18,2) '$.dealerPrice',
            [DistributorPrice] DECIMAL(18,2) '$.distributorPrice',
            [RetailPrice] DECIMAL(18,2) '$.retailPrice',
            [MinimumStock] DECIMAL(18,3) '$.minimumStock',
            [OpeningStock] DECIMAL(18,3) '$.openingStock',
            [PackConfiguration] NVARCHAR(120) '$.packConfiguration',
            [ImageUrl] NVARCHAR(500) '$.imageUrl',
            [Status] NVARCHAR(12) '$.status') AS j
        WHERE t.Id=@Id AND t.IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END; SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'FinishedProduct',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'FinishedProduct record updated.' ELSE N'FinishedProduct record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDPRODUCT_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.FinishedProduct SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@DeletedBy,N'FinishedProduct',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_FINISHEDPRODUCT_DELETE"}');
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'FinishedProduct record archived.' ELSE N'FinishedProduct record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
