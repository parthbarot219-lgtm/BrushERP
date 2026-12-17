CREATE OR ALTER PROCEDURE dbo.USP_PRODUCTIONENTRY_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.ProductionEntry e JOIN dbo.ProductionOrder o ON o.Id=e.ProductionOrderId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId LEFT JOIN dbo.Worker w ON w.Id=e.WorkerId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT e.Id AS id,e.ProductionOrderId AS productionOrderId,e.EntryDate AS entryDate,e.WorkerId AS workerId,w.Name AS workerName,p.Id AS productId,p.Name AS productName,e.ProducedQuantity AS producedQuantity,e.AcceptedQuantity AS acceptedQuantity,e.WastageQuantity AS wastageQuantity,e.LabourCharges AS labourCharges,e.Remarks AS remarks FROM dbo.ProductionEntry e JOIN dbo.ProductionOrder o ON o.Id=e.ProductionOrderId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId LEFT JOIN dbo.Worker w ON w.Id=e.WorkerId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%' ORDER BY e.EntryDate DESC,e.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Production entries loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_QUALITYCHECKPOINT_LIST
 @QualityInspectionId BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.QualityInspection WHERE Id=@QualityInspectionId) BEGIN SET @ResultJson=N'[]';SET @Message=N'Quality inspection was not found.';SET @IsSucceeded=0;RETURN;END
 SET @ResultJson=(SELECT Id AS id,QualityInspectionId AS qualityInspectionId,CheckpointName AS checkpointName,Result AS result,DefectQuantity AS defectQuantity,Remarks AS remarks,CreatedAt AS createdAt FROM dbo.QualityCheckpoint WHERE QualityInspectionId=@QualityInspectionId ORDER BY Id FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Quality checkpoints loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_QUALITYCHECKPOINT_INSERT
 @QualityInspectionId BIGINT,@CheckpointName NVARCHAR(80),@Result NVARCHAR(20),@DefectQuantity DECIMAL(18,3),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @CheckpointName NOT IN(N'Brush bristle quality',N'Bristle fixing',N'Handle quality',N'Ferrule fitting',N'Glue quality',N'Finishing',N'Size verification',N'Packaging quality',N'Roller fabric quality',N'Roller frame quality') THROW 50431,N'Select a supported quality checkpoint.',1;
  IF @Result NOT IN(N'Passed',N'Failed',N'Rework Required') OR @DefectQuantity<0 OR (@Result=N'Passed' AND @DefectQuantity<>0) OR (@Result<>N'Passed' AND @DefectQuantity<=0) THROW 50432,N'Checkpoint result and defect quantity are inconsistent.',1;
  BEGIN TRANSACTION;
  DECLARE @Rework DECIMAL(18,3),@Rejected DECIMAL(18,3),@Inspected DECIMAL(18,3),@Existing DECIMAL(18,3);
  SELECT @Rework=ReworkQuantity,@Rejected=RejectedQuantity,@Inspected=InspectedQuantity FROM dbo.QualityInspection WITH(UPDLOCK,HOLDLOCK) WHERE Id=@QualityInspectionId;
  IF @Inspected IS NULL THROW 50433,N'Quality inspection was not found.',1;
  SELECT @Existing=COALESCE(SUM(DefectQuantity),0) FROM dbo.QualityCheckpoint WITH(UPDLOCK,HOLDLOCK) WHERE QualityInspectionId=@QualityInspectionId;
  IF @Existing+@DefectQuantity>@Rework+@Rejected THROW 50434,N'Checkpoint defect quantities cannot exceed the inspection rework and rejected totals.',1;
  INSERT dbo.QualityCheckpoint(QualityInspectionId,CheckpointName,Result,DefectQuantity,Remarks,CreatedBy) VALUES(@QualityInspectionId,@CheckpointName,@Result,@DefectQuantity,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'QualityCheckpoint',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @QualityInspectionId AS qualityInspectionId,@CheckpointName AS checkpointName,@Result AS result,@DefectQuantity AS defectQuantity FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Quality checkpoint saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PRODUCTIONENTRY_INSERT
 @ProductionOrderId BIGINT,@EntryDate DATE,@WorkerId BIGINT=NULL,@ProducedQuantity DECIMAL(18,3),@AcceptedQuantity DECIMAL(18,3),@WastageQuantity DECIMAL(18,3),@LabourCharges DECIMAL(18,2),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @ProducedQuantity<=0 OR @AcceptedQuantity<0 OR @WastageQuantity<0 OR @AcceptedQuantity+@WastageQuantity>@ProducedQuantity OR @LabourCharges<0 THROW 50401,N'Production quantities or labour charges are invalid.',1;
  BEGIN TRANSACTION;
  DECLARE @OrderQuantity DECIMAL(18,3),@PlannedStart DATE,@Status NVARCHAR(30),@ProductId BIGINT,@OrderWorker BIGINT,@ProducedToDate DECIMAL(18,3),@Worker BIGINT;
  SELECT @OrderQuantity=Quantity,@PlannedStart=PlannedStart,@Status=Status,@ProductId=ProductId,@OrderWorker=WorkerId FROM dbo.ProductionOrder WITH(UPDLOCK,HOLDLOCK) WHERE Id=@ProductionOrderId AND IsDeleted=0;
  IF @OrderQuantity IS NULL THROW 50402,N'Production order was not found.',1;
  IF @Status<>N'In Progress' THROW 50403,N'Material issue must be posted and the order must be in progress before production entry.',1;
  IF @EntryDate<@PlannedStart THROW 50404,N'Production date cannot be before the planned start date.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.MaterialIssue WHERE ProductionOrderId=@ProductionOrderId) THROW 50405,N'Issue materials before recording production.',1;
  SET @Worker=COALESCE(@WorkerId,@OrderWorker);
  IF @Worker IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Worker WHERE Id=@Worker AND IsDeleted=0 AND Status=N'Active') THROW 50406,N'Select an active worker.',1;
  SELECT @ProducedToDate=COALESCE(SUM(ProducedQuantity),0) FROM dbo.ProductionEntry WITH(UPDLOCK,HOLDLOCK) WHERE ProductionOrderId=@ProductionOrderId;
  IF @ProducedToDate+@ProducedQuantity>@OrderQuantity THROW 50407,N'Produced quantity would exceed the production order quantity.',1;
  INSERT dbo.ProductionEntry(ProductionOrderId,EntryDate,WorkerId,ProducedQuantity,AcceptedQuantity,WastageQuantity,LabourCharges,Remarks,CreatedBy) VALUES(@ProductionOrderId,@EntryDate,@Worker,@ProducedQuantity,@AcceptedQuantity,@WastageQuantity,@LabourCharges,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  UPDATE dbo.JobCard SET Status=N'In Progress',WorkerId=COALESCE(WorkerId,@Worker),StartTime=COALESCE(StartTime,SYSUTCDATETIME()) WHERE ProductionOrderId=@ProductionOrderId AND Status=N'Not Started';
  IF @ProducedToDate+@ProducedQuantity=@OrderQuantity UPDATE dbo.ProductionOrder SET Status=N'Quality Checking',UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@ProductionOrderId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'ProductionEntry',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @ProductionOrderId AS productionOrderId,@ProducedQuantity AS produced,@AcceptedQuantity AS accepted,@WastageQuantity AS wastage,@LabourCharges AS labourCharges FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Production entry recorded.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_QUALITYINSPECTION_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.QualityInspection q JOIN dbo.ProductionOrder o ON o.Id=q.ProductionOrderId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR q.Inspector LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT q.Id AS id,q.ProductionOrderId AS productionOrderId,q.InspectionDate AS inspectionDate,q.Inspector AS inspector,p.Id AS productId,p.Name AS productName,q.InspectedQuantity AS inspectedQuantity,q.PassedQuantity AS passedQuantity,q.ReworkQuantity AS reworkQuantity,q.RejectedQuantity AS rejectedQuantity,q.Remarks AS remarks,q.MovementId AS movementId,COALESCE(r.ReworkedOk,0) AS reworkedOkQuantity,COALESCE(r.Failed,0) AS failedReworkQuantity,q.ReworkQuantity-COALESCE(r.ReworkedOk,0)-COALESCE(r.Failed,0) AS pendingReworkQuantity FROM dbo.QualityInspection q JOIN dbo.ProductionOrder o ON o.Id=q.ProductionOrderId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId OUTER APPLY(SELECT SUM(ReworkedOkQuantity) AS ReworkedOk,SUM(FailedQuantity) AS Failed FROM dbo.ReworkEntry WHERE QualityInspectionId=q.Id) r WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR q.Inspector LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%' ORDER BY q.InspectionDate DESC,q.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Quality inspections loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_QUALITYINSPECTION_INSERT
 @ProductionOrderId BIGINT,@InspectionDate DATE,@Inspector NVARCHAR(120),@InspectedQuantity DECIMAL(18,3),@PassedQuantity DECIMAL(18,3),@ReworkQuantity DECIMAL(18,3),@RejectedQuantity DECIMAL(18,3),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @InspectedQuantity<=0 OR @PassedQuantity<0 OR @ReworkQuantity<0 OR @RejectedQuantity<0 OR @PassedQuantity+@ReworkQuantity+@RejectedQuantity<>@InspectedQuantity OR NULLIF(LTRIM(RTRIM(@Inspector)),N'') IS NULL THROW 50411,N'Inspection quantities or inspector are invalid. Passed, rework and rejected must equal inspected.',1;
  BEGIN TRANSACTION;
  DECLARE @ProductId BIGINT,@OrderQuantity DECIMAL(18,3),@PlannedStart DATE,@Status NVARCHAR(30),@Produced DECIMAL(18,3),@Accepted DECIMAL(18,3),@PassedToDate DECIMAL(18,3),@InspectedToDate DECIMAL(18,3),@MovementId BIGINT=NULL,@MovementMessage NVARCHAR(4000),@MovementSucceeded BIT,@Reference NVARCHAR(120),@TotalRework DECIMAL(18,3),@TotalReworked DECIMAL(18,3);
  SELECT @ProductId=o.ProductId,@OrderQuantity=o.Quantity,@PlannedStart=o.PlannedStart,@Status=o.Status FROM dbo.ProductionOrder o WITH(UPDLOCK,HOLDLOCK) WHERE o.Id=@ProductionOrderId AND o.IsDeleted=0;
  IF @ProductId IS NULL THROW 50412,N'Production order was not found.',1;
  IF @Status NOT IN(N'In Progress',N'Quality Checking') THROW 50413,N'Only an in-progress or quality-checking order can be inspected.',1;
  IF @InspectionDate<@PlannedStart THROW 50414,N'Inspection date cannot be before planned production start.',1;
  SELECT @Produced=COALESCE(SUM(ProducedQuantity),0),@Accepted=COALESCE(SUM(AcceptedQuantity),0) FROM dbo.ProductionEntry WITH(UPDLOCK,HOLDLOCK) WHERE ProductionOrderId=@ProductionOrderId;
  IF @Produced=0 THROW 50415,N'Record production before quality inspection.',1;
  SELECT @InspectedToDate=COALESCE(SUM(InspectedQuantity),0) FROM dbo.QualityInspection WITH(UPDLOCK,HOLDLOCK) WHERE ProductionOrderId=@ProductionOrderId;
  IF @InspectedToDate+@InspectedQuantity>@Produced THROW 50416,N'Inspection quantity exceeds uninspected production.',1;
  SELECT @PassedToDate=COALESCE(SUM(PassedQuantity),0) FROM dbo.QualityInspection WHERE ProductionOrderId=@ProductionOrderId;
  IF @PassedToDate+@PassedQuantity>@Accepted THROW 50418,N'Quality passed quantity cannot exceed production-entry accepted quantity.',1;
  INSERT dbo.QualityInspection(ProductionOrderId,InspectionDate,Inspector,InspectedQuantity,PassedQuantity,ReworkQuantity,RejectedQuantity,Remarks,CreatedBy) VALUES(@ProductionOrderId,@InspectionDate,LTRIM(RTRIM(@Inspector)),@InspectedQuantity,@PassedQuantity,@ReworkQuantity,@RejectedQuantity,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  IF @PassedQuantity>0
  BEGIN
   SET @Reference=N'QC-'+CONVERT(NVARCHAR(30),@ReturnId);SET @MovementMessage=NULL;SET @MovementSucceeded=0;
   EXEC dbo.USP_FINISHEDGOODSMOVEMENT_INSERT @ProductId=@ProductId,@MovementDate=@InspectionDate,@MovementType=N'Production Inward',@Quantity=@PassedQuantity,@Condition=N'Good',@Reference=@Reference,@Remarks=N'Quality-inspected production accepted',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementSucceeded OUTPUT;
   IF @MovementSucceeded=0 THROW 50417,@MovementMessage,1;
   UPDATE dbo.QualityInspection SET MovementId=@MovementId WHERE Id=@ReturnId;
  END
  SELECT @InspectedToDate=@InspectedToDate+@InspectedQuantity;
  SELECT @TotalRework=COALESCE(SUM(ReworkQuantity),0) FROM dbo.QualityInspection WHERE ProductionOrderId=@ProductionOrderId;
  SELECT @TotalReworked=COALESCE(SUM(r.ReworkedOkQuantity+r.FailedQuantity),0) FROM dbo.ReworkEntry r JOIN dbo.QualityInspection q ON q.Id=r.QualityInspectionId WHERE q.ProductionOrderId=@ProductionOrderId;
  IF @Produced>=@OrderQuantity AND @InspectedToDate>=@Produced AND @TotalRework=@TotalReworked
  BEGIN
   UPDATE dbo.ProductionOrder SET Status=N'Completed',UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@ProductionOrderId;
   UPDATE dbo.JobCard SET Status=N'Completed',CompletionTime=COALESCE(CompletionTime,SYSUTCDATETIME()) WHERE ProductionOrderId=@ProductionOrderId AND Status=N'In Progress';
  END
  ELSE IF @Produced>=@OrderQuantity UPDATE dbo.ProductionOrder SET Status=N'Quality Checking',UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@ProductionOrderId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'QualityInspection',CONVERT(NVARCHAR(120),@ReturnId),N'Inspect',(SELECT @ProductionOrderId AS productionOrderId,@InspectedQuantity AS inspected,@PassedQuantity AS passed,@ReworkQuantity AS rework,@RejectedQuantity AS rejected,@MovementId AS stockMovementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Quality inspection recorded; passed quantity posted to finished-goods stock.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_REWORKENTRY_LIST
 @QualityInspectionId BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResultJson=(SELECT r.Id AS id,r.QualityInspectionId AS qualityInspectionId,r.EntryDate AS entryDate,r.ReworkedOkQuantity AS reworkedOkQuantity,r.FailedQuantity AS failedQuantity,r.Remarks AS remarks,r.MovementId AS movementId FROM dbo.ReworkEntry r WHERE r.QualityInspectionId=@QualityInspectionId ORDER BY r.EntryDate,r.Id FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Rework entries loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_JOBCARD_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.JobCard j JOIN dbo.ProductionOrder o ON o.Id=j.ProductionOrderId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId LEFT JOIN dbo.Worker w ON w.Id=j.WorkerId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR w.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT j.Id AS id,j.ProductionOrderId AS productionOrderId,j.WorkerId AS workerId,w.Name AS workerName,j.StartTime AS startTime,j.CompletionTime AS completionTime,j.Status AS status,j.CreationType AS creationType,j.Remarks AS remarks,o.OrderDate AS orderDate,p.Code AS productCode,p.Name AS productName,o.Size AS size,o.Quantity AS quantity,o.BomVersion AS bomVersion,o.PlannedStart AS plannedStart,o.ExpectedCompletion AS expectedCompletion FROM dbo.JobCard j JOIN dbo.ProductionOrder o ON o.Id=j.ProductionOrderId JOIN dbo.FinishedProduct p ON p.Id=o.ProductId LEFT JOIN dbo.Worker w ON w.Id=j.WorkerId WHERE @SearchValue IS NULL OR p.Name LIKE N'%'+@SearchValue+N'%' OR w.Name LIKE N'%'+@SearchValue+N'%' OR CONVERT(NVARCHAR(30),o.Id) LIKE N'%'+@SearchValue+N'%' ORDER BY j.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Job cards loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_REWORKENTRY_INSERT
 @QualityInspectionId BIGINT,@EntryDate DATE,@ReworkedOkQuantity DECIMAL(18,3),@FailedQuantity DECIMAL(18,3),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  IF @ReworkedOkQuantity<0 OR @FailedQuantity<0 OR @ReworkedOkQuantity+@FailedQuantity<=0 THROW 50421,N'Rework quantities must include a positive reworked or failed quantity.',1;
  BEGIN TRANSACTION;
  DECLARE @OrderId BIGINT,@ProductId BIGINT,@InspectionDate DATE,@ReworkQuantity DECIMAL(18,3),@Processed DECIMAL(18,3),@MovementId BIGINT=NULL,@MovementMessage NVARCHAR(4000),@MovementSucceeded BIT,@Reference NVARCHAR(120),@Produced DECIMAL(18,3),@OrderQuantity DECIMAL(18,3),@Inspected DECIMAL(18,3),@Pending DECIMAL(18,3);
  SELECT @OrderId=q.ProductionOrderId,@ProductId=o.ProductId,@InspectionDate=q.InspectionDate,@ReworkQuantity=q.ReworkQuantity FROM dbo.QualityInspection q WITH(UPDLOCK,HOLDLOCK) JOIN dbo.ProductionOrder o WITH(UPDLOCK,HOLDLOCK) ON o.Id=q.ProductionOrderId WHERE q.Id=@QualityInspectionId AND o.IsDeleted=0;
  IF @OrderId IS NULL THROW 50422,N'Quality inspection was not found.',1;
  IF @EntryDate<@InspectionDate THROW 50423,N'Rework date cannot be before inspection date.',1;
  SELECT @Processed=COALESCE(SUM(ReworkedOkQuantity+FailedQuantity),0) FROM dbo.ReworkEntry WITH(UPDLOCK,HOLDLOCK) WHERE QualityInspectionId=@QualityInspectionId;
  IF @Processed+@ReworkedOkQuantity+@FailedQuantity>@ReworkQuantity THROW 50424,N'Rework result exceeds the inspection quantity awaiting rework.',1;
  INSERT dbo.ReworkEntry(QualityInspectionId,EntryDate,ReworkedOkQuantity,FailedQuantity,Remarks,CreatedBy) VALUES(@QualityInspectionId,@EntryDate,@ReworkedOkQuantity,@FailedQuantity,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  IF @ReworkedOkQuantity>0
  BEGIN
   SET @Reference=N'RW-'+CONVERT(NVARCHAR(30),@ReturnId);SET @MovementMessage=NULL;SET @MovementSucceeded=0;
   EXEC dbo.USP_FINISHEDGOODSMOVEMENT_INSERT @ProductId=@ProductId,@MovementDate=@EntryDate,@MovementType=N'Production Inward',@Quantity=@ReworkedOkQuantity,@Condition=N'Good',@Reference=@Reference,@Remarks=N'Rework accepted',@UserId=@UserId,@ReturnId=@MovementId OUTPUT,@Message=@MovementMessage OUTPUT,@IsSucceeded=@MovementSucceeded OUTPUT;
   IF @MovementSucceeded=0 THROW 50425,@MovementMessage,1;
   UPDATE dbo.ReworkEntry SET MovementId=@MovementId WHERE Id=@ReturnId;
  END
  SELECT @Produced=COALESCE(SUM(e.ProducedQuantity),0) FROM dbo.ProductionEntry e WHERE e.ProductionOrderId=@OrderId;
  SELECT @OrderQuantity=Quantity FROM dbo.ProductionOrder WHERE Id=@OrderId;
  SELECT @Inspected=COALESCE(SUM(InspectedQuantity),0) FROM dbo.QualityInspection WHERE ProductionOrderId=@OrderId;
  SELECT @Pending=COALESCE(SUM(q.ReworkQuantity),0)-COALESCE(SUM(x.Processed),0) FROM dbo.QualityInspection q OUTER APPLY(SELECT SUM(ReworkedOkQuantity+FailedQuantity) AS Processed FROM dbo.ReworkEntry WHERE QualityInspectionId=q.Id) x WHERE q.ProductionOrderId=@OrderId;
  IF @Produced>=@OrderQuantity AND @Inspected>=@Produced AND @Pending=0
  BEGIN
   UPDATE dbo.ProductionOrder SET Status=N'Completed',UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@OrderId;
   UPDATE dbo.JobCard SET Status=N'Completed',CompletionTime=COALESCE(CompletionTime,SYSUTCDATETIME()) WHERE ProductionOrderId=@OrderId AND Status=N'In Progress';
  END
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'ReworkEntry',CONVERT(NVARCHAR(120),@ReturnId),N'Rework',(SELECT @QualityInspectionId AS inspectionId,@ReworkedOkQuantity AS reworkedOk,@FailedQuantity AS failed,@MovementId AS stockMovementId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT;SET @Message=N'Rework result recorded.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK;SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO
