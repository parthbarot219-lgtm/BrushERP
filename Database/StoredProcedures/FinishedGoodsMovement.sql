CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDGOODSMOVEMENT_LIST
    @ProductId BIGINT=NULL,@SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,
    @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.FinishedGoodsMovement m JOIN dbo.FinishedProduct p ON p.Id=m.ProductId
    WHERE (@ProductId IS NULL OR m.ProductId=@ProductId) AND (@SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR p.Code LIKE N'%'+@SearchValue+N'%' OR m.Barcode LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT m.Id AS id,m.ProductId AS productId,p.Code AS productCode,p.Name AS productName,p.Unit AS unit,m.MovementDate AS movementDate,
        m.MovementType AS movementType,m.Quantity AS quantity,m.Condition AS condition,m.Reference AS reference,m.Barcode AS barcode,m.Remarks AS remarks,m.CreatedBy AS createdBy,m.CreatedAt AS createdAt
    FROM dbo.FinishedGoodsMovement m JOIN dbo.FinishedProduct p ON p.Id=m.ProductId
    WHERE (@ProductId IS NULL OR m.ProductId=@ProductId) AND (@SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR p.Code LIKE N'%'+@SearchValue+N'%' OR m.Barcode LIKE N'%'+@SearchValue+N'%')
    ORDER BY m.MovementDate DESC,m.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Finished-goods movements loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDGOODSMOVEMENT_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT m.Id AS id,m.ProductId AS productId,p.Code AS productCode,p.Name AS productName,p.Unit AS unit,m.MovementDate AS movementDate,
        m.MovementType AS movementType,m.Quantity AS quantity,m.Condition AS condition,m.Reference AS reference,m.Barcode AS barcode,m.Remarks AS remarks,m.CreatedBy AS createdBy,m.CreatedAt AS createdAt
    FROM dbo.FinishedGoodsMovement m JOIN dbo.FinishedProduct p ON p.Id=m.ProductId WHERE m.Id=@Id FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Finished-goods movement loaded.' ELSE N'Movement was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDGOODSMOVEMENT_INSERT
    @ProductId BIGINT,@MovementDate DATE,@MovementType NVARCHAR(30),@Quantity DECIMAL(18,3),@Condition NVARCHAR(10)=N'NA',
    @Reference NVARCHAR(120)=NULL,@Barcode NVARCHAR(80)=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Code NVARCHAR(50),@ProductBarcode NVARCHAR(80),@OpeningStock DECIMAL(18,3),@OnHand DECIMAL(18,3),@Reserved DECIMAL(18,3),@Available DECIMAL(18,3),@ReferenceReserved DECIMAL(18,3);
    BEGIN TRY
        IF @Quantity<=0 THROW 50201,N'Quantity must be greater than zero.',1;
        IF @MovementType=N'Sales Return' AND @Condition NOT IN(N'Good',N'Damaged') THROW 50202,N'Select whether the returned goods are Good or Damaged.',1;
        IF @MovementType NOT IN(N'Reserve',N'Release Reservation',N'Outward',N'Sales Return',N'Damaged',N'Adjust +',N'Adjust -',N'Production Inward') THROW 50207,N'Finished-goods movement type is invalid.',1;
        BEGIN TRANSACTION;
        SELECT @Code=Code,@ProductBarcode=Barcode,@OpeningStock=OpeningStock FROM dbo.FinishedProduct WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ProductId AND IsDeleted=0;
        IF @OpeningStock IS NULL THROW 50203,N'Finished product was not found.',1;
        IF NULLIF(@Barcode,N'') IS NOT NULL AND @ProductBarcode IS NOT NULL AND @Barcode<>@ProductBarcode
            THROW 50204,N'Barcode does not match the selected finished product.',1;
        SELECT @OnHand=@OpeningStock+COALESCE(SUM(CASE
            WHEN MovementType IN(N'Adjust +',N'Production Inward') THEN Quantity
            WHEN MovementType IN(N'Adjust -',N'Outward',N'Damaged') THEN -Quantity
            WHEN MovementType=N'Sales Return' AND Condition=N'Good' THEN Quantity ELSE 0 END),0),
            @Reserved=COALESCE(SUM(CASE WHEN MovementType=N'Reserve' THEN Quantity WHEN MovementType=N'Release Reservation' THEN -Quantity ELSE 0 END),0)
        FROM dbo.FinishedGoodsMovement WITH(UPDLOCK,HOLDLOCK) WHERE ProductId=@ProductId;
        SET @Available=@OnHand-@Reserved;
        IF @MovementType=N'Release Reservation' AND @Reference LIKE N'SO-%'
        BEGIN
            SELECT @ReferenceReserved=COALESCE(SUM(CASE WHEN MovementType=N'Reserve' THEN Quantity WHEN MovementType=N'Release Reservation' THEN -Quantity ELSE 0 END),0)
            FROM dbo.FinishedGoodsMovement WITH(UPDLOCK,HOLDLOCK) WHERE ProductId=@ProductId AND Reference=@Reference;
            IF @Quantity>@ReferenceReserved THROW 50208,N'Release quantity exceeds the reservation for this sales order.',1;
        END
        IF @MovementType=N'Release Reservation' AND @Quantity>@Reserved THROW 50205,N'Release quantity exceeds the reserved quantity.',1;
        IF @MovementType IN(N'Reserve',N'Outward',N'Damaged',N'Adjust -') AND @Quantity>@Available
            THROW 50206,N'Negative stock blocked: quantity exceeds finished-goods available stock.',1;
        INSERT dbo.FinishedGoodsMovement(ProductId,MovementDate,MovementType,Quantity,Condition,Reference,Barcode,Remarks,CreatedBy)
        VALUES(@ProductId,@MovementDate,@MovementType,@Quantity,@Condition,NULLIF(@Reference,N''),COALESCE(NULLIF(@Barcode,N''),@ProductBarcode),NULLIF(@Remarks,N''),@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'FinishedGoods',CONVERT(NVARCHAR(120),@ReturnId),N'PostMovement',
            (SELECT @ProductId AS productId,@MovementType AS movementType,@Quantity AS quantity,@Condition AS condition,@Reference AS reference FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION; SET @Message=N'Finished-goods movement posted.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @ReturnId=NULL; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDGOODS_STOCK_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.vw_FinishedGoodsStock WHERE @SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%' OR Code LIKE N'%'+@SearchValue+N'%';
    SET @ResultJson=(SELECT ProductId AS productId,Code AS code,Name AS name,Unit AS unit,MinimumStock AS minimumStock,OpeningStock AS openingStock,
        OnHandQuantity AS onHandQuantity,ReservedQuantity AS reservedQuantity,AvailableQuantity AS availableQuantity,DamagedQuantity AS damagedQuantity,Barcode AS barcode
    FROM dbo.vw_FinishedGoodsStock WHERE @SearchValue IS NULL OR Name LIKE N'%'+@SearchValue+N'%' OR Code LIKE N'%'+@SearchValue+N'%'
    ORDER BY Name,ProductId OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Finished-goods stock loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_FINISHEDGOODS_GETBYBARCODE
    @Barcode NVARCHAR(80),@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT ProductId AS productId,Code AS code,Name AS name,Unit AS unit,Barcode AS barcode,MinimumStock AS minimumStock,
        OnHandQuantity AS onHandQuantity,ReservedQuantity AS reservedQuantity,AvailableQuantity AS availableQuantity,DamagedQuantity AS damagedQuantity
    FROM dbo.vw_FinishedGoodsStock WHERE Barcode=@Barcode FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Barcode found.' ELSE N'No finished product matches this barcode.' END;
END;
GO
