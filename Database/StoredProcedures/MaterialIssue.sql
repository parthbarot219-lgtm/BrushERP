CREATE OR ALTER PROCEDURE dbo.USP_MATERIALISSUE_LIST
 @ProductionOrderId BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResultJson=(SELECT i.Id AS id,i.ProductionOrderId AS productionOrderId,i.MaterialId AS materialId,m.Code AS materialCode,m.Name AS materialName,m.Unit AS unit,i.IssueDate AS issueDate,i.RequiredQuantity AS requiredQuantity,i.IssuedQuantity AS issuedQuantity,i.ReturnedQuantity AS returnedQuantity,i.WastageQuantity AS wastageQuantity,i.MovementId AS movementId FROM dbo.MaterialIssue i JOIN dbo.RawMaterial m ON m.Id=i.MaterialId WHERE i.ProductionOrderId=@ProductionOrderId ORDER BY m.Name FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Material issue lines loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_MATERIALISSUE_POST
 @ProductionOrderId BIGINT,@IssueDate DATE,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @ProductId BIGINT,@BomVersion NVARCHAR(30),@OrderQty DECIMAL(18,3),@PlannedStart DATE,@Status NVARCHAR(30),@MaterialId BIGINT,@Required DECIMAL(18,3),@Location NVARCHAR(120),@MovementId BIGINT,@MovementMessage NVARCHAR(4000),@MovementSucceeded BIT,@Reference NVARCHAR(120);
  SELECT @ProductId=ProductId,@BomVersion=BomVersion,@OrderQty=Quantity,@PlannedStart=PlannedStart,@Status=Status FROM dbo.ProductionOrder WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ProductionOrderId AND IsDeleted=0;
  IF @ProductId IS NULL THROW 50321,N'Production order was not found.',1;
  IF @Status<>N'Ready for Production' THROW 50322,N'Order must be approved with all required materials available before issue.',1;
  IF @IssueDate<@PlannedStart THROW 50323,N'Material issue date cannot be before planned production start.',1;
  IF EXISTS(SELECT 1 FROM dbo.MaterialIssue WHERE ProductionOrderId=@ProductionOrderId) THROW 50324,N'Materials have already been issued for this order.',1;
  DECLARE issue_cursor CURSOR LOCAL FAST_FORWARD FOR
   SELECT b.MaterialId,CEILING(SUM(@OrderQty*b.QuantityPerPiece*(1+b.WastagePercent/100))*1000)/1000.0,m.StorageLocation
   FROM dbo.BillOfMaterial b JOIN dbo.RawMaterial m ON m.Id=b.MaterialId
   WHERE b.ProductId=@ProductId AND b.Version=@BomVersion AND b.EffectiveDate<=@PlannedStart
   GROUP BY b.MaterialId,m.StorageLocation ORDER BY b.MaterialId;
  OPEN issue_cursor; FETCH NEXT FROM issue_cursor INTO @MaterialId,@Required,@Location;
  WHILE @@FETCH_STATUS=0
  BEGIN
   SET @MovementId=NULL;SET @MovementMessage=NULL;SET @MovementSucceeded=0;SET @Reference=N'PO-'+CONVERT(NVARCHAR(30),@ProductionOrderId);
   EXEC dbo.USP_RAWMATERIALMOVEMENT_INSERT @MaterialId=@MaterialId,@MovementDate=@IssueDate,@MovementType=N'Issue to Production',@Quantity=@Required,@Rate=0,@Reference=@Reference,@FromLocation=@Location,@Remarks=N'Production order material issue',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementSucceeded OUTPUT;
   IF @MovementSucceeded=0 THROW 50325,@MovementMessage,1;
   INSERT dbo.MaterialIssue(ProductionOrderId,MaterialId,IssueDate,RequiredQuantity,IssuedQuantity,MovementId,CreatedBy) VALUES(@ProductionOrderId,@MaterialId,@IssueDate,@Required,@Required,@MovementId,@UserId);
   SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
   FETCH NEXT FROM issue_cursor INTO @MaterialId,@Required,@Location;
  END
  CLOSE issue_cursor; DEALLOCATE issue_cursor;
  UPDATE dbo.ProductionOrder SET Status=N'In Progress',UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@ProductionOrderId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'ProductionOrder',CONVERT(NVARCHAR(120),@ProductionOrderId),N'MaterialIssue',(SELECT COUNT_BIG(1) AS materialLines FROM dbo.MaterialIssue WHERE ProductionOrderId=@ProductionOrderId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'BOM materials issued in full.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF CURSOR_STATUS('local','issue_cursor')>=0 CLOSE issue_cursor; IF CURSOR_STATUS('local','issue_cursor')>-3 DEALLOCATE issue_cursor; IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_MATERIALISSUE_ADJUSTMENT_LIST
 @MaterialIssueId BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResultJson=(SELECT a.Id AS id,a.MaterialIssueId AS materialIssueId,a.AdjustmentDate AS adjustmentDate,a.ReturnedQuantity AS returnedQuantity,a.WastageQuantity AS wastageQuantity,a.MovementId AS movementId,a.Remarks AS remarks FROM dbo.MaterialIssueAdjustment a WHERE a.MaterialIssueId=@MaterialIssueId ORDER BY a.AdjustmentDate,a.Id FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Material issue adjustments loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_MATERIALISSUE_ADJUSTMENT_INSERT
 @MaterialIssueId BIGINT,@AdjustmentDate DATE,@ReturnedQuantity DECIMAL(18,3),@WastageQuantity DECIMAL(18,3),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @ReturnedQuantity<0 OR @WastageQuantity<0 OR @ReturnedQuantity+@WastageQuantity<=0 THROW 50331,N'Return and wastage quantities must include a positive value.',1;
  BEGIN TRANSACTION;
  DECLARE @OrderId BIGINT,@MaterialId BIGINT,@Issued DECIMAL(18,3),@Returned DECIMAL(18,3),@Wastage DECIMAL(18,3),@IssueDate DATE,@Location NVARCHAR(120),@MovementId BIGINT=NULL,@MovementReference NVARCHAR(120),@MovementMessage NVARCHAR(4000),@MovementSucceeded BIT;
  SELECT @OrderId=i.ProductionOrderId,@MaterialId=i.MaterialId,@Issued=i.IssuedQuantity,@Returned=i.ReturnedQuantity,@Wastage=i.WastageQuantity,@IssueDate=i.IssueDate,@Location=m.StorageLocation FROM dbo.MaterialIssue i WITH(UPDLOCK,HOLDLOCK) JOIN dbo.RawMaterial m ON m.Id=i.MaterialId WHERE i.Id=@MaterialIssueId;
  IF @OrderId IS NULL THROW 50332,N'Material issue line was not found.',1;
  IF @AdjustmentDate<@IssueDate THROW 50333,N'Adjustment date cannot be before the issue date.',1;
  IF @Returned+@Wastage+@ReturnedQuantity+@WastageQuantity>@Issued THROW 50334,N'Return plus wastage cannot exceed the material quantity issued.',1;
  INSERT dbo.MaterialIssueAdjustment(MaterialIssueId,AdjustmentDate,ReturnedQuantity,WastageQuantity,Remarks,CreatedBy) VALUES(@MaterialIssueId,@AdjustmentDate,@ReturnedQuantity,@WastageQuantity,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  IF @ReturnedQuantity>0
  BEGIN
   SET @MovementReference=N'MIR-'+CONVERT(NVARCHAR(30),@ReturnId);SET @MovementMessage=NULL;SET @MovementSucceeded=0;
   EXEC dbo.USP_RAWMATERIALMOVEMENT_INSERT @MaterialId=@MaterialId,@MovementDate=@AdjustmentDate,@MovementType=N'Return from Production',@Quantity=@ReturnedQuantity,@Rate=0,@Reference=@MovementReference,@ToLocation=@Location,@Remarks=N'Returned from production order',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementSucceeded OUTPUT;
   IF @MovementSucceeded=0 THROW 50335,@MovementMessage,1;
   UPDATE dbo.MaterialIssueAdjustment SET MovementId=@MovementId WHERE Id=@ReturnId;
  END
  UPDATE dbo.MaterialIssue SET ReturnedQuantity=ReturnedQuantity+@ReturnedQuantity,WastageQuantity=WastageQuantity+@WastageQuantity WHERE Id=@MaterialIssueId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'MaterialIssue',CONVERT(NVARCHAR(120),@MaterialIssueId),N'ReturnWastage',(SELECT @OrderId AS productionOrderId,@MaterialId AS materialId,@ReturnedQuantity AS returned,@WastageQuantity AS wastage,@MovementId AS movementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Material return and wastage recorded.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
