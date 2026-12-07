CREATE OR ALTER PROCEDURE dbo.USP_PACKAGINGCONFIGURATION_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PackagingConfiguration c JOIN dbo.FinishedProduct p ON p.Id=c.ProductId LEFT JOIN dbo.DealerCustomer d ON d.Id=c.CustomerId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR c.ConfigurationName LIKE N'%'+@SearchValue+N'%' OR d.BusinessName LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT c.Id AS id,c.ProductId AS productId,p.Code AS productCode,p.Name AS productName,c.ConfigurationName AS configurationName,c.CustomerId AS customerId,d.BusinessName AS customerName,c.IndividualPackType AS individualPackType,c.PiecesPerBox AS piecesPerBox,c.BoxesPerCarton AS boxesPerCarton,c.Status AS status FROM dbo.PackagingConfiguration c JOIN dbo.FinishedProduct p ON p.Id=c.ProductId LEFT JOIN dbo.DealerCustomer d ON d.Id=c.CustomerId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR c.ConfigurationName LIKE N'%'+@SearchValue+N'%' OR d.BusinessName LIKE N'%'+@SearchValue+N'%' ORDER BY c.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Packaging configurations loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_PACKINGENTRY_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PackingEntry e JOIN dbo.PackagingConfiguration c ON c.Id=e.ConfigurationId JOIN dbo.FinishedProduct p ON p.Id=c.ProductId LEFT JOIN dbo.Worker w ON w.Id=e.WorkerId WHERE @SearchValue IS NULL OR c.ConfigurationName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR w.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),e.Id) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT e.Id AS id,e.EntryDate AS entryDate,e.ConfigurationId AS configurationId,c.ConfigurationName AS configurationName,p.Id AS productId,p.Code AS productCode,p.Name AS productName,e.PiecesPacked AS piecesPacked,e.BoxesPacked AS boxesPacked,e.CartonsPacked AS cartonsPacked,e.WorkerId AS workerId,w.Name AS workerName,e.Remarks AS remarks,(SELECT x.MaterialId AS materialId,m.Code AS materialCode,m.Name AS materialName,x.ConsumedQuantity AS consumedQuantity,x.MovementId AS movementId FROM dbo.PackingEntryMaterial x JOIN dbo.RawMaterial m ON m.Id=x.MaterialId WHERE x.PackingEntryId=e.Id FOR JSON PATH) AS materials FROM dbo.PackingEntry e JOIN dbo.PackagingConfiguration c ON c.Id=e.ConfigurationId JOIN dbo.FinishedProduct p ON p.Id=c.ProductId LEFT JOIN dbo.Worker w ON w.Id=e.WorkerId WHERE @SearchValue IS NULL OR c.ConfigurationName LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%' OR w.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),e.Id) LIKE N'%'+@SearchValue+N'%' ORDER BY e.EntryDate DESC,e.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Packing entries loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_PACKINGENTRY_INSERT
 @EntryDate DATE,@ConfigurationId BIGINT,@PiecesPacked DECIMAL(18,3),@WorkerId BIGINT=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @PiecesPacked<=0 OR ROUND(@PiecesPacked,0)<>@PiecesPacked THROW 50521,N'Packed piece quantity must be a positive whole number.',1;
  BEGIN TRANSACTION;
  DECLARE @PiecesPerBox DECIMAL(18,3),@BoxesPerCarton DECIMAL(18,3),@Boxes DECIMAL(18,3),@Cartons DECIMAL(18,3),@MovementId BIGINT,@MovementMessage NVARCHAR(4000),@MovementOk BIT,@MaterialId BIGINT,@Consumed DECIMAL(18,3),@Location NVARCHAR(120),@BomLevel NVARCHAR(12),@QuantityPerUnit DECIMAL(18,6),@Reference NVARCHAR(120);
  SELECT @PiecesPerBox=c.PiecesPerBox,@BoxesPerCarton=c.BoxesPerCarton FROM dbo.PackagingConfiguration c WITH(UPDLOCK,HOLDLOCK) WHERE c.Id=@ConfigurationId AND c.Status=N'Active';
  IF @PiecesPerBox IS NULL THROW 50522,N'Select an active packaging configuration.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.PackagingBOM WHERE ConfigurationId=@ConfigurationId) THROW 50523,N'Add packaging BOM materials before recording packing.',1;
  IF @WorkerId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Worker WHERE Id=@WorkerId AND IsDeleted=0 AND Status=N'Active') THROW 50524,N'Select an active worker.',1;
  SET @Boxes=CEILING(@PiecesPacked/@PiecesPerBox);SET @Cartons=CEILING(@Boxes/@BoxesPerCarton);
  CREATE TABLE #Required(MaterialId BIGINT PRIMARY KEY,Consumed DECIMAL(18,3) NOT NULL,Processed BIT NOT NULL DEFAULT(0));
  DECLARE bom_cursor CURSOR LOCAL FAST_FORWARD FOR
      SELECT b.MaterialId,b.Level,b.QuantityPerUnit
      FROM dbo.PackagingBOM b JOIN dbo.RawMaterial m ON m.Id=b.MaterialId AND m.IsDeleted=0 AND m.Status=N'Active'
      WHERE b.ConfigurationId=@ConfigurationId;
  OPEN bom_cursor;
  FETCH NEXT FROM bom_cursor INTO @MaterialId,@BomLevel,@QuantityPerUnit;
  WHILE @@FETCH_STATUS=0
  BEGIN
      IF @BomLevel=N'Individual' SET @Consumed=CONVERT(DECIMAL(18,3),@PiecesPacked*@QuantityPerUnit);
      ELSE IF @BomLevel=N'Box' SET @Consumed=CONVERT(DECIMAL(18,3),@Boxes*@QuantityPerUnit);
      ELSE SET @Consumed=CONVERT(DECIMAL(18,3),@Cartons*@QuantityPerUnit);
      IF EXISTS(SELECT 1 FROM #Required WHERE MaterialId=@MaterialId)
          UPDATE #Required SET Consumed=Consumed-(0-@Consumed) WHERE MaterialId=@MaterialId;
      ELSE INSERT #Required(MaterialId,Consumed) VALUES(@MaterialId,@Consumed);
      FETCH NEXT FROM bom_cursor INTO @MaterialId,@BomLevel,@QuantityPerUnit;
  END;
  CLOSE bom_cursor;DEALLOCATE bom_cursor;
  IF EXISTS(SELECT 1 FROM dbo.PackagingBOM b LEFT JOIN dbo.RawMaterial m ON m.Id=b.MaterialId AND m.IsDeleted=0 AND m.Status=N'Active' WHERE b.ConfigurationId=@ConfigurationId AND m.Id IS NULL) THROW 50525,N'Packaging BOM contains an inactive or deleted material.',1;
  IF EXISTS(SELECT 1 FROM #Required r LEFT JOIN dbo.vw_RawMaterialStock s ON s.MaterialId=r.MaterialId WHERE r.Consumed>COALESCE(s.OnHandQuantity,0)) THROW 50526,N'Insufficient packaging material stock. No packing or stock movements were posted.',1;
  INSERT dbo.PackingEntry(EntryDate,ConfigurationId,PiecesPacked,BoxesPacked,CartonsPacked,WorkerId,Remarks,CreatedBy) VALUES(@EntryDate,@ConfigurationId,@PiecesPacked,@Boxes,@Cartons,@WorkerId,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  WHILE EXISTS(SELECT 1 FROM #Required WHERE Processed=0)
  BEGIN
   SELECT TOP(1) @MaterialId=MaterialId,@Consumed=Consumed FROM #Required WHERE Processed=0 ORDER BY MaterialId;
   SELECT @Location=StorageLocation FROM dbo.RawMaterial WHERE Id=@MaterialId;
   SET @MovementId=NULL;SET @MovementMessage=NULL;SET @MovementOk=0;
   SET @Reference=CONCAT(N'PKG-',CONVERT(NVARCHAR(30),@ReturnId));
   EXEC dbo.USP_RAWMATERIALMOVEMENT_INSERT @MaterialId=@MaterialId,@MovementDate=@EntryDate,@MovementType=N'Packaging Consumption',@Quantity=@Consumed,@Rate=0,@Reference=@Reference,@FromLocation=@Location,@Remarks=N'Packaging material consumption',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementOk OUTPUT;
   IF @MovementOk=0 THROW 50527,@MovementMessage,1;
   INSERT dbo.PackingEntryMaterial(PackingEntryId,MaterialId,ConsumedQuantity,MovementId) VALUES(@ReturnId,@MaterialId,@Consumed,@MovementId);
   UPDATE #Required SET Processed=1 WHERE MaterialId=@MaterialId;
  END
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PackingEntry',CONVERT(NVARCHAR(120),@ReturnId),N'Post',(SELECT @ConfigurationId AS configurationId,@PiecesPacked AS pieces,@Boxes AS boxes,@Cartons AS cartons FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Packing entry posted and packaging materials consumed.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_PACKAGINGCONFIGURATION_INSERT
 @ProductId BIGINT,@ConfigurationName NVARCHAR(100),@CustomerId BIGINT=NULL,@IndividualPackType NVARCHAR(20),@PiecesPerBox DECIMAL(18,3),@BoxesPerCarton DECIMAL(18,3),@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0 AND Status=N'Active') THROW 50501,N'Select an active finished product.',1;
  IF @CustomerId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer WHERE Id=@CustomerId AND IsDeleted=0 AND Status=N'Active') THROW 50502,N'Select an active customer.',1;
  IF @ConfigurationName IS NULL OR NULLIF(LTRIM(RTRIM(@ConfigurationName)),N'') IS NULL OR @PiecesPerBox<=0 OR @BoxesPerCarton<=0 THROW 50503,N'Configuration name and pack quantities are required.',1;
  BEGIN TRANSACTION;
  INSERT dbo.PackagingConfiguration(ProductId,ConfigurationName,CustomerId,IndividualPackType,PiecesPerBox,BoxesPerCarton,CreatedBy) VALUES(@ProductId,LTRIM(RTRIM(@ConfigurationName)),@CustomerId,@IndividualPackType,@PiecesPerBox,@BoxesPerCarton,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PackagingConfiguration',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @ProductId AS productId,@ConfigurationName AS configurationName,@CustomerId AS customerId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Packaging configuration saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_PACKAGINGBOM_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PackagingBOM b JOIN dbo.PackagingConfiguration c ON c.Id=b.ConfigurationId JOIN dbo.FinishedProduct p ON p.Id=c.ProductId JOIN dbo.RawMaterial m ON m.Id=b.MaterialId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR c.ConfigurationName LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT b.Id AS id,b.ConfigurationId AS configurationId,c.ConfigurationName AS configurationName,p.Name AS productName,b.MaterialId AS materialId,m.Code AS materialCode,m.Name AS materialName,m.Unit AS unit,b.Level AS level,b.QuantityPerUnit AS quantityPerUnit,b.WastagePercent AS wastagePercent FROM dbo.PackagingBOM b JOIN dbo.PackagingConfiguration c ON c.Id=b.ConfigurationId JOIN dbo.FinishedProduct p ON p.Id=c.ProductId JOIN dbo.RawMaterial m ON m.Id=b.MaterialId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR c.ConfigurationName LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' ORDER BY b.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Packaging BOM lines loaded.';SET @IsSucceeded=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.USP_PACKAGINGBOM_INSERT
 @ConfigurationId BIGINT,@MaterialId BIGINT,@Level NVARCHAR(12),@QuantityPerUnit DECIMAL(18,6),@WastagePercent DECIMAL(7,3),@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF NOT EXISTS(SELECT 1 FROM dbo.PackagingConfiguration WHERE Id=@ConfigurationId AND Status=N'Active') THROW 50511,N'Select an active packaging configuration.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE Id=@MaterialId AND IsDeleted=0 AND Status=N'Active') THROW 50512,N'Select an active packaging material.',1;
  IF @QuantityPerUnit<=0 OR @WastagePercent NOT BETWEEN 0 AND 100 THROW 50513,N'Packaging quantity and wastage are invalid.',1;
  BEGIN TRANSACTION;
  INSERT dbo.PackagingBOM(ConfigurationId,MaterialId,Level,QuantityPerUnit,WastagePercent,CreatedBy) VALUES(@ConfigurationId,@MaterialId,@Level,@QuantityPerUnit,@WastagePercent,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PackagingBOM',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @ConfigurationId AS configurationId,@MaterialId AS materialId,@Level AS level,@QuantityPerUnit AS quantityPerUnit FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Packaging BOM line saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
