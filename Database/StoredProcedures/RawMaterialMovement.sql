CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALMOVEMENT_LIST
    @MaterialId BIGINT=NULL,@SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,
    @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.RawMaterialMovement m JOIN dbo.RawMaterial r ON r.Id=m.MaterialId
    WHERE (@MaterialId IS NULL OR m.MaterialId=@MaterialId) AND (@SearchValue IS NULL OR r.Name LIKE N'%'+@SearchValue+N'%' OR r.Code LIKE N'%'+@SearchValue+N'%' OR m.Reference LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT m.Id AS id,m.MaterialId AS materialId,r.Code AS materialCode,r.Name AS materialName,r.Unit AS unit,
        m.MovementDate AS movementDate,m.MovementType AS movementType,m.Quantity AS quantity,m.Rate AS rate,m.Reference AS reference,
        m.FromLocation AS fromLocation,m.ToLocation AS toLocation,m.Remarks AS remarks,m.CreatedBy AS createdBy,m.CreatedAt AS createdAt
    FROM dbo.RawMaterialMovement m JOIN dbo.RawMaterial r ON r.Id=m.MaterialId
    WHERE (@MaterialId IS NULL OR m.MaterialId=@MaterialId) AND (@SearchValue IS NULL OR r.Name LIKE N'%'+@SearchValue+N'%' OR r.Code LIKE N'%'+@SearchValue+N'%' OR m.Reference LIKE N'%'+@SearchValue+N'%')
    ORDER BY m.MovementDate DESC,m.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Raw material movements loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALMOVEMENT_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT m.Id AS id,m.MaterialId AS materialId,r.Code AS materialCode,r.Name AS materialName,r.Unit AS unit,
        m.MovementDate AS movementDate,m.MovementType AS movementType,m.Quantity AS quantity,m.Rate AS rate,m.Reference AS reference,
        m.FromLocation AS fromLocation,m.ToLocation AS toLocation,m.Remarks AS remarks,m.CreatedBy AS createdBy,m.CreatedAt AS createdAt
    FROM dbo.RawMaterialMovement m JOIN dbo.RawMaterial r ON r.Id=m.MaterialId WHERE m.Id=@Id FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Raw material movement loaded.' ELSE N'Movement was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIAL_STOCK_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.vw_RawMaterialStock WHERE @SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%' OR Code LIKE N'%'+@SearchValue+N'%';
    SET @ResultJson=(SELECT MaterialId AS materialId,Code AS code,Name AS name,Unit AS unit,MinimumStock AS minimumStock,OpeningStock AS openingStock,
        StorageLocation AS storageLocation,OnHandQuantity AS onHandQuantity,DamagedQuantity AS damagedQuantity,SupplierReturnQuantity AS supplierReturnQuantity
    FROM dbo.vw_RawMaterialStock WHERE @SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%' OR Code LIKE N'%'+@SearchValue+N'%'
    ORDER BY Name,MaterialId OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Raw-material stock loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_RAWMATERIALMOVEMENT_INSERT
    @MaterialId BIGINT,@MovementDate DATE,@MovementType NVARCHAR(30),@Quantity DECIMAL(18,3),@Rate DECIMAL(18,4)=0,
    @Reference NVARCHAR(120)=NULL,@FromLocation NVARCHAR(120)=NULL,@ToLocation NVARCHAR(120)=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @OpeningStock DECIMAL(18,3),@CurrentStock DECIMAL(18,3),@StorageLocation NVARCHAR(120),@SourceStock DECIMAL(18,3);
    BEGIN TRY
        IF @Quantity<=0 THROW 50001,N'Quantity must be greater than zero.',1;
        IF @Rate<0 THROW 50002,N'Rate cannot be negative.',1;
        BEGIN TRANSACTION;
        SELECT @OpeningStock=OpeningStock,@StorageLocation=StorageLocation FROM dbo.RawMaterial WITH(UPDLOCK,HOLDLOCK) WHERE Id=@MaterialId AND IsDeleted=0;
        IF @OpeningStock IS NULL THROW 50003,N'Raw material was not found.',1;
        SELECT @CurrentStock=@OpeningStock+COALESCE(SUM(CASE MovementType
            WHEN N'Opening' THEN Quantity WHEN N'Purchase Inward' THEN Quantity WHEN N'Return from Production' THEN Quantity WHEN N'Adjust +' THEN Quantity
            WHEN N'Issue to Production' THEN -Quantity WHEN N'Packaging Consumption' THEN -Quantity WHEN N'Adjust -' THEN -Quantity WHEN N'Damaged' THEN -Quantity WHEN N'Return to Supplier' THEN -Quantity ELSE 0 END),0)
        FROM dbo.RawMaterialMovement WITH(UPDLOCK,HOLDLOCK) WHERE MaterialId=@MaterialId;

        IF @MovementType=N'Transfer'
        BEGIN
            IF NULLIF(LTRIM(RTRIM(@FromLocation)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@ToLocation)),N'') IS NULL OR @FromLocation=@ToLocation
                THROW 50004,N'A transfer requires different source and destination locations.',1;
            SELECT @SourceStock=CASE WHEN @StorageLocation=@FromLocation THEN @OpeningStock ELSE 0 END+COALESCE(SUM(CASE
                WHEN MovementType=N'Transfer' AND FromLocation=@FromLocation THEN -Quantity
                WHEN MovementType=N'Transfer' AND ToLocation=@FromLocation THEN Quantity
                WHEN MovementType IN(N'Opening',N'Purchase Inward',N'Return from Production',N'Adjust +') AND ToLocation=@FromLocation THEN Quantity
                WHEN MovementType IN(N'Issue to Production',N'Packaging Consumption',N'Adjust -',N'Damaged',N'Return to Supplier') AND FromLocation=@FromLocation THEN -Quantity
                ELSE 0 END),0)
            FROM dbo.RawMaterialMovement WITH(UPDLOCK,HOLDLOCK) WHERE MaterialId=@MaterialId;
            IF @Quantity>@SourceStock THROW 50005,N'Transfer quantity exceeds stock at the source location.',1;
        END
        ELSE IF @MovementType IN(N'Issue to Production',N'Packaging Consumption',N'Adjust -',N'Damaged',N'Return to Supplier')
        BEGIN
            IF @Quantity>@CurrentStock THROW 50006,N'Negative stock blocked: movement quantity exceeds available stock.',1;
            IF NULLIF(LTRIM(RTRIM(@FromLocation)),N'') IS NOT NULL
            BEGIN
                SELECT @SourceStock=CASE WHEN @StorageLocation=@FromLocation THEN @OpeningStock ELSE 0 END+COALESCE(SUM(CASE
                    WHEN MovementType=N'Transfer' AND FromLocation=@FromLocation THEN -Quantity
                    WHEN MovementType=N'Transfer' AND ToLocation=@FromLocation THEN Quantity
                    WHEN MovementType IN(N'Opening',N'Purchase Inward',N'Return from Production',N'Adjust +') AND ToLocation=@FromLocation THEN Quantity
                    WHEN MovementType IN(N'Issue to Production',N'Packaging Consumption',N'Adjust -',N'Damaged',N'Return to Supplier') AND FromLocation=@FromLocation THEN -Quantity
                    ELSE 0 END),0)
                FROM dbo.RawMaterialMovement WITH(UPDLOCK,HOLDLOCK) WHERE MaterialId=@MaterialId;
                IF @Quantity>@SourceStock THROW 50007,N'Movement quantity exceeds stock at the selected location.',1;
            END
        END
        INSERT dbo.RawMaterialMovement(MaterialId,MovementDate,MovementType,Quantity,Rate,Reference,FromLocation,ToLocation,Remarks,CreatedBy)
        VALUES(@MaterialId,@MovementDate,@MovementType,@Quantity,@Rate,NULLIF(@Reference,N''),NULLIF(@FromLocation,N''),NULLIF(@ToLocation,N''),NULLIF(@Remarks,N''),@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'RawMaterialStock',CONVERT(NVARCHAR(120),@ReturnId),N'PostMovement',
            (SELECT @MaterialId AS materialId,@MovementType AS movementType,@Quantity AS quantity,@FromLocation AS fromLocation,@ToLocation AS toLocation FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION; SET @Message=N'Raw material movement posted.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
