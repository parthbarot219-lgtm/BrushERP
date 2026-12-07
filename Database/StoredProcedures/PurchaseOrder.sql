CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEORDER_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PurchaseOrder p JOIN dbo.Supplier s ON s.Id=p.SupplierId JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR m.Code LIKE N'%'+@SearchValue+N'%');
 SET @ResultJson=(SELECT p.Id AS id,p.OrderDate AS orderDate,p.SupplierId AS supplierId,s.Name AS supplierName,p.MaterialId AS materialId,m.Code AS materialCode,m.Name AS materialName,m.Unit AS unit,p.RequisitionId AS requisitionId,p.Quantity AS quantity,p.Rate AS rate,p.ExpectedDate AS expectedDate,p.Status AS status,p.Remarks AS remarks,COALESCE(g.ReceivedQuantity,0) AS receivedQuantity,COALESCE(g.AcceptedQuantity,0) AS acceptedQuantity,COALESCE(r.ReturnedQuantity,0) AS returnedQuantity,COALESCE(i.BilledQuantity,0) AS billedQuantity FROM dbo.PurchaseOrder p JOIN dbo.Supplier s ON s.Id=p.SupplierId JOIN dbo.RawMaterial m ON m.Id=p.MaterialId OUTER APPLY(SELECT SUM(ReceivedQuantity) AS ReceivedQuantity,SUM(AcceptedQuantity) AS AcceptedQuantity FROM dbo.PurchaseGRN WHERE PurchaseOrderId=p.Id) g OUTER APPLY(SELECT SUM(BilledQuantity) AS BilledQuantity FROM dbo.PurchaseInvoice WHERE PurchaseOrderId=p.Id) i OUTER APPLY(SELECT SUM(Quantity) AS ReturnedQuantity FROM dbo.PurchaseReturn WHERE PurchaseOrderId=p.Id) r WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR s.Name LIKE N'%'+@SearchValue+N'%' OR m.Name LIKE N'%'+@SearchValue+N'%' OR m.Code LIKE N'%'+@SearchValue+N'%') ORDER BY p.OrderDate DESC,p.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Purchase orders loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEORDER_INSERT
 @OrderDate DATE,@SupplierId BIGINT,@MaterialId BIGINT,@Quantity DECIMAL(18,3),@Rate DECIMAL(18,4),@ExpectedDate DATE=NULL,@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 OR @Rate<0 THROW 50211,N'Quantity must be positive and rate cannot be negative.',1;
  IF @ExpectedDate IS NOT NULL AND @ExpectedDate<@OrderDate THROW 50212,N'Expected date cannot be before order date.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.Supplier WHERE Id=@SupplierId AND IsDeleted=0 AND Status=N'Active') THROW 50213,N'Select an active supplier.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE Id=@MaterialId AND IsDeleted=0 AND Status=N'Active') THROW 50214,N'Select an active raw material.',1;
  BEGIN TRANSACTION;
  INSERT dbo.PurchaseOrder(OrderDate,SupplierId,MaterialId,Quantity,Rate,ExpectedDate,Remarks,CreatedBy) VALUES(@OrderDate,@SupplierId,@MaterialId,@Quantity,@Rate,@ExpectedDate,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseOrder',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @SupplierId AS supplierId,@MaterialId AS materialId,@Quantity AS quantity,@Rate AS rate FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT TRANSACTION;
  SET @Message=N'Draft purchase order created.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEORDER_STATUS
 @Id BIGINT,@Status NVARCHAR(12),@UserId BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Status NOT IN(N'Approved',N'Cancelled') THROW 50215,N'Purchase order status transition is invalid.',1;
  BEGIN TRANSACTION;
  UPDATE dbo.PurchaseOrder SET Status=@Status,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0 AND Status=N'Draft';
  IF @@ROWCOUNT=0 THROW 50216,N'Only a draft purchase order can be approved or cancelled.',1;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseOrder',CONVERT(NVARCHAR(120),@Id),N'StatusChange',(SELECT @Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Purchase order status updated.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO
