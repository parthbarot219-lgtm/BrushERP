CREATE OR ALTER PROCEDURE dbo.USP_BOM_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.BillOfMaterial b JOIN dbo.FinishedProduct p ON p.Id=b.ProductId JOIN dbo.RawMaterial m ON m.Id=b.MaterialId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR b.Version LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT b.Id AS id,b.ProductId AS productId,p.Code AS productCode,p.Name AS productName,b.Version AS version,b.MaterialId AS materialId,m.Code AS materialCode,m.Name AS materialName,m.Unit AS unit,b.QuantityPerPiece AS quantityPerPiece,b.WastagePercent AS wastagePercent,b.LabourPerPiece AS labourPerPiece,b.EffectiveDate AS effectiveDate FROM dbo.BillOfMaterial b JOIN dbo.FinishedProduct p ON p.Id=b.ProductId JOIN dbo.RawMaterial m ON m.Id=b.MaterialId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR b.Version LIKE N'%'+@SearchValue+N'%' ORDER BY p.Name,b.Version,m.Name OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Bill of materials loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_BOM_INSERT
 @ProductId BIGINT,@Version NVARCHAR(30),@MaterialId BIGINT,@QuantityPerPiece DECIMAL(18,6),@WastagePercent DECIMAL(7,3),@LabourPerPiece DECIMAL(18,4),@EffectiveDate DATE,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @QuantityPerPiece<=0 OR @WastagePercent NOT BETWEEN 0 AND 100 OR @LabourPerPiece<0 OR NULLIF(LTRIM(RTRIM(@Version)),N'') IS NULL THROW 50301,N'BOM version, quantity, wastage or labour value is invalid.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0 AND Status=N'Active') THROW 50302,N'Select an active finished product.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE Id=@MaterialId AND IsDeleted=0 AND Status=N'Active') THROW 50303,N'Select an active raw material.',1;
  IF EXISTS(SELECT 1 FROM dbo.BillOfMaterial WHERE ProductId=@ProductId AND Version=@Version AND (EffectiveDate<>@EffectiveDate OR LabourPerPiece<>@LabourPerPiece)) THROW 50304,N'All lines in a BOM version must share its effective date and labour per piece.',1;
  BEGIN TRANSACTION;
  INSERT dbo.BillOfMaterial(ProductId,Version,MaterialId,QuantityPerPiece,WastagePercent,LabourPerPiece,EffectiveDate,CreatedBy) VALUES(@ProductId,LTRIM(RTRIM(@Version)),@MaterialId,@QuantityPerPiece,@WastagePercent,@LabourPerPiece,@EffectiveDate,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'BillOfMaterial',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @ProductId AS productId,@Version AS version,@MaterialId AS materialId,@QuantityPerPiece AS quantityPerPiece FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'BOM material line created.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PRODUCTIONORDER_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.ProductionOrder o JOIN dbo.FinishedProduct p ON p.Id=o.ProductId LEFT JOIN dbo.Worker w ON w.Id=o.WorkerId WHERE o.IsDeleted=0 AND (@SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR o.BomVersion LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%');
 SET @ResultJson=(SELECT o.Id AS id,o.OrderDate AS orderDate,o.ProductId AS productId,p.Code AS productCode,p.Name AS productName,o.Size AS size,o.Quantity AS quantity,o.BomVersion AS bomVersion,o.PlannedStart AS plannedStart,o.ExpectedCompletion AS expectedCompletion,o.WorkerId AS workerId,w.Name AS workerName,o.Status AS status,o.Remarks AS remarks FROM dbo.ProductionOrder o JOIN dbo.FinishedProduct p ON p.Id=o.ProductId LEFT JOIN dbo.Worker w ON w.Id=o.WorkerId WHERE o.IsDeleted=0 AND (@SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR o.BomVersion LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%') ORDER BY o.OrderDate DESC,o.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Production orders loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PRODUCTIONORDER_INSERT
 @OrderDate DATE,@ProductId BIGINT,@Size NVARCHAR(50)=NULL,@Quantity DECIMAL(18,3),@BomVersion NVARCHAR(30),@PlannedStart DATE,@ExpectedCompletion DATE,@WorkerId BIGINT=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 OR @PlannedStart<@OrderDate OR @ExpectedCompletion<@PlannedStart THROW 50311,N'Production quantity or dates are invalid.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0 AND Status=N'Active') THROW 50312,N'Select an active finished product.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.BillOfMaterial WHERE ProductId=@ProductId AND Version=@BomVersion AND EffectiveDate<=@PlannedStart) THROW 50313,N'No effective BOM version exists for this product and planned start date.',1;
  IF @WorkerId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Worker WHERE Id=@WorkerId AND IsDeleted=0 AND Status=N'Active') THROW 50314,N'Select an active worker.',1;
  BEGIN TRANSACTION;
  INSERT dbo.ProductionOrder(OrderDate,ProductId,Size,Quantity,BomVersion,PlannedStart,ExpectedCompletion,WorkerId,Remarks,CreatedBy) VALUES(@OrderDate,@ProductId,NULLIF(@Size,N''),@Quantity,@BomVersion,@PlannedStart,@ExpectedCompletion,@WorkerId,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.JobCard(ProductionOrderId,WorkerId,Status,CreatedBy) VALUES(@ReturnId,@WorkerId,N'Not Started',@UserId);
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'ProductionOrder',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @ProductId AS productId,@BomVersion AS bomVersion,@Quantity AS quantity FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Draft production order created.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_JOBCARD_OPTIONS
 @ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResultJson=(SELECT
  JSON_QUERY((SELECT DISTINCT p.Id AS id,p.Code AS code,p.Name AS name,p.Size AS size
   FROM dbo.FinishedProduct p JOIN dbo.BillOfMaterial b ON b.ProductId=p.Id
   WHERE p.IsDeleted=0 AND p.Status=N'Active' FOR JSON PATH)) AS products,
  JSON_QUERY((SELECT w.Id AS id,w.Name AS name FROM dbo.Worker w
   WHERE w.IsDeleted=0 AND w.Status=N'Active' ORDER BY w.Name,w.Id FOR JSON PATH)) AS workers,
  JSON_QUERY((SELECT b.ProductId AS productId,b.Version AS version,b.EffectiveDate AS effectiveDate
   FROM dbo.BillOfMaterial b JOIN dbo.FinishedProduct p ON p.Id=b.ProductId
   WHERE p.IsDeleted=0 AND p.Status=N'Active'
   GROUP BY b.ProductId,b.Version,b.EffectiveDate
   ORDER BY b.ProductId,b.EffectiveDate DESC,b.Version FOR JSON PATH)) AS bomVersions
  FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 SET @ResultJson=COALESCE(@ResultJson,N'{"products":[],"workers":[],"bomVersions":[]}');
 SET @Message=N'Job card options loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_JOBCARD_CREATE_MANUAL
 @OrderDate DATE,@ProductId BIGINT,@Size NVARCHAR(50)=NULL,@Quantity DECIMAL(18,3),
 @BomVersion NVARCHAR(30),@PlannedStart DATE,@ExpectedCompletion DATE,@WorkerId BIGINT=NULL,
 @Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
 @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 OR @PlannedStart<@OrderDate OR @ExpectedCompletion<@PlannedStart
   THROW 50320,N'Job card quantity or dates are invalid.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0 AND Status=N'Active')
   THROW 50321,N'Select an active finished product.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.BillOfMaterial WHERE ProductId=@ProductId AND Version=@BomVersion AND EffectiveDate<=@PlannedStart)
   THROW 50322,N'No effective BOM version exists for this product and planned start date.',1;
  IF @WorkerId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Worker WHERE Id=@WorkerId AND IsDeleted=0 AND Status=N'Active')
   THROW 50323,N'Select an active worker.',1;
  BEGIN TRANSACTION;
  INSERT dbo.ProductionOrder(OrderDate,ProductId,Size,Quantity,BomVersion,PlannedStart,ExpectedCompletion,WorkerId,Status,Remarks,CreatedBy)
  VALUES(@OrderDate,@ProductId,NULLIF(@Size,N''),@Quantity,@BomVersion,@PlannedStart,@ExpectedCompletion,@WorkerId,N'Draft',NULLIF(@Remarks,N''),@UserId);
  DECLARE @ProductionOrderId BIGINT=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.JobCard(ProductionOrderId,WorkerId,Status,CreationType,Remarks,CreatedBy)
  VALUES(@ProductionOrderId,@WorkerId,N'Not Started',N'Manual',NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
  VALUES(@UserId,N'JobCard',N'JC-'+CONVERT(NVARCHAR(30),@ReturnId),N'ManualCreate',
   (SELECT @ProductionOrderId AS productionOrderId,@ProductId AS productId,@Quantity AS quantity,@BomVersion AS bomVersion FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Manual job card created.'; SET @IsSucceeded=1;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0;
 END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PRODUCTIONORDER_STATUS
 @Id BIGINT,@Status NVARCHAR(30),@UserId BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Status NOT IN(N'Approved',N'Cancelled') THROW 50315,N'Production order transition is invalid.',1;
  BEGIN TRANSACTION;
  DECLARE @ProductId BIGINT,@BomVersion NVARCHAR(30),@OrderQty DECIMAL(18,3),@PlannedStart DATE,@CurrentStatus NVARCHAR(30),@EffectiveStatus NVARCHAR(30)=@Status;
  SELECT @ProductId=ProductId,@BomVersion=BomVersion,@OrderQty=Quantity,@PlannedStart=PlannedStart,@CurrentStatus=Status FROM dbo.ProductionOrder WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id AND IsDeleted=0;
  IF @ProductId IS NULL THROW 50316,N'Production order was not found.',1;
  IF @Status=N'Approved'
  BEGIN
   IF @CurrentStatus NOT IN(N'Draft',N'Material Pending',N'Ready for Production') THROW 50317,N'Only a draft or unstarted order can be approved or rechecked.',1;
   IF EXISTS(SELECT b.MaterialId FROM dbo.BillOfMaterial b JOIN dbo.vw_RawMaterialStock s ON s.MaterialId=b.MaterialId WHERE b.ProductId=@ProductId AND b.Version=@BomVersion AND b.EffectiveDate<=@PlannedStart GROUP BY b.MaterialId,s.OnHandQuantity HAVING s.OnHandQuantity<CEILING(SUM(@OrderQty*b.QuantityPerPiece*(1+b.WastagePercent/100))*1000)/1000.0) SET @EffectiveStatus=N'Material Pending' ELSE SET @EffectiveStatus=N'Ready for Production';
  END
  ELSE IF @CurrentStatus NOT IN(N'Draft',N'Material Pending',N'Ready for Production') THROW 50318,N'Only an unstarted production order can be cancelled.',1;
  UPDATE dbo.ProductionOrder SET Status=@EffectiveStatus,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id;
  IF @EffectiveStatus=N'Cancelled' UPDATE dbo.JobCard SET Status=N'Cancelled' WHERE ProductionOrderId=@Id AND Status=N'Not Started';
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'ProductionOrder',CONVERT(NVARCHAR(120),@Id),N'StatusChange',(SELECT @CurrentStatus AS previousStatus,@EffectiveStatus AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=CASE WHEN @EffectiveStatus=N'Material Pending' THEN N'Order approved, but required materials are short.' WHEN @EffectiveStatus=N'Ready for Production' THEN N'Order approved and materials are available.' ELSE N'Production order cancelled.' END; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO
