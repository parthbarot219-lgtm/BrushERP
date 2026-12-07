CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEGRN_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PurchaseGRN g JOIN dbo.PurchaseOrder p ON p.Id=g.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=p.SupplierId JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR g.ChallanNumber LIKE N'%'+@SearchValue+N'%';
 SET @ResultJson=(SELECT g.Id AS id,g.ReceiptDate AS receiptDate,g.PurchaseOrderId AS purchaseOrderId,g.ReceivedQuantity AS receivedQuantity,g.AcceptedQuantity AS acceptedQuantity,g.QualityResult AS qualityResult,g.ChallanNumber AS challanNumber,g.Remarks AS remarks,g.MovementId AS movementId,s.Name AS supplierName,m.Name AS materialName,m.Code AS materialCode,m.Unit AS unit FROM dbo.PurchaseGRN g JOIN dbo.PurchaseOrder p ON p.Id=g.PurchaseOrderId JOIN dbo.Supplier s ON s.Id=p.SupplierId JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE @SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR g.ChallanNumber LIKE N'%'+@SearchValue+N'%' ORDER BY g.ReceiptDate DESC,g.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Goods receipts loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEGRN_INSERT
 @ReceiptDate DATE,@PurchaseOrderId BIGINT,@ReceivedQuantity DECIMAL(18,3),@AcceptedQuantity DECIMAL(18,3),@ChallanNumber NVARCHAR(80)=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @ReceivedQuantity<=0 OR @AcceptedQuantity<0 OR @AcceptedQuantity>@ReceivedQuantity THROW 50221,N'Accepted quantity must be between zero and received quantity.',1;
  BEGIN TRANSACTION;
  DECLARE @MaterialId BIGINT,@Ordered DECIMAL(18,3),@Rate DECIMAL(18,4),@Status NVARCHAR(12),@OrderDate DATE,@AlreadyReceived DECIMAL(18,3),@MovementId BIGINT=NULL,@QualityResult NVARCHAR(20),@StorageLocation NVARCHAR(120);
  SELECT @MaterialId=p.MaterialId,@Ordered=p.Quantity,@Rate=p.Rate,@Status=p.Status,@OrderDate=p.OrderDate,@StorageLocation=m.StorageLocation FROM dbo.PurchaseOrder p WITH(UPDLOCK,HOLDLOCK) JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE p.Id=@PurchaseOrderId AND p.IsDeleted=0;
  IF @MaterialId IS NULL THROW 50222,N'Purchase order was not found.',1;
  IF @Status<>N'Approved' THROW 50223,N'Goods can be received only against an approved purchase order.',1;
  IF @ReceiptDate<@OrderDate THROW 50225,N'Receipt date cannot be before the purchase order date.',1;
  SELECT @AlreadyReceived=COALESCE(SUM(ReceivedQuantity),0) FROM dbo.PurchaseGRN WITH(UPDLOCK,HOLDLOCK) WHERE PurchaseOrderId=@PurchaseOrderId;
  IF @AlreadyReceived+@ReceivedQuantity>@Ordered THROW 50224,N'Received quantity would exceed the remaining purchase order quantity.',1;
  SET @QualityResult=CASE WHEN @AcceptedQuantity=0 THEN N'Rejected' WHEN @AcceptedQuantity=@ReceivedQuantity THEN N'Passed' ELSE N'Partly Accepted' END;
  INSERT dbo.PurchaseGRN(ReceiptDate,PurchaseOrderId,ReceivedQuantity,AcceptedQuantity,QualityResult,ChallanNumber,Remarks,CreatedBy) VALUES(@ReceiptDate,@PurchaseOrderId,@ReceivedQuantity,@AcceptedQuantity,@QualityResult,NULLIF(@ChallanNumber,N''),NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  IF @AcceptedQuantity>0
  BEGIN
   INSERT dbo.RawMaterialMovement(MaterialId,MovementDate,MovementType,Quantity,Rate,Reference,ToLocation,Remarks,CreatedBy)
   VALUES(@MaterialId,@ReceiptDate,N'Purchase Inward',@AcceptedQuantity,@Rate,N'GRN-'+CONVERT(NVARCHAR(30),@ReturnId),@StorageLocation,N'Accepted purchase receipt',@UserId);
   SET @MovementId=CONVERT(BIGINT,SCOPE_IDENTITY());
   INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'RawMaterialStock',CONVERT(NVARCHAR(120),@MovementId),N'PurchaseInward',(SELECT @MaterialId AS materialId,@AcceptedQuantity AS quantity,@ReturnId AS grnId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  END
  UPDATE dbo.PurchaseGRN SET MovementId=@MovementId WHERE Id=@ReturnId;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseGRN',CONVERT(NVARCHAR(120),@ReturnId),N'Receive',(SELECT @PurchaseOrderId AS purchaseOrderId,@ReceivedQuantity AS receivedQuantity,@AcceptedQuantity AS acceptedQuantity,@QualityResult AS qualityResult FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT TRANSACTION; SET @Message=N'Goods receipt and quality check saved.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO
