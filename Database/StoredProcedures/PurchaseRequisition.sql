CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEREQUISITION_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END; SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PurchaseRequisition p JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR m.Name LIKE N'%'+@SearchValue+N'%' OR m.Code LIKE N'%'+@SearchValue+N'%' OR p.RequestedBy LIKE N'%'+@SearchValue+N'%');
 SET @ResultJson=(SELECT p.Id AS id,p.RequisitionDate AS requisitionDate,p.MaterialId AS materialId,m.Code AS materialCode,m.Name AS materialName,m.Unit AS unit,p.Quantity AS quantity,p.RequiredBy AS requiredBy,p.RequestedBy AS requestedBy,p.Status AS status,p.Remarks AS remarks FROM dbo.PurchaseRequisition p JOIN dbo.RawMaterial m ON m.Id=p.MaterialId WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR m.Name LIKE N'%'+@SearchValue+N'%' OR m.Code LIKE N'%'+@SearchValue+N'%' OR p.RequestedBy LIKE N'%'+@SearchValue+N'%') ORDER BY p.RequisitionDate DESC,p.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Purchase requisitions loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEREQUISITION_INSERT
 @RequisitionDate DATE,@MaterialId BIGINT,@Quantity DECIMAL(18,3),@RequiredBy DATE=NULL,@RequestedBy NVARCHAR(120),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Quantity<=0 THROW 50201,N'Requisition quantity must be greater than zero.',1;
  IF @RequiredBy IS NOT NULL AND @RequiredBy<@RequisitionDate THROW 50202,N'Required-by date cannot be before requisition date.',1;
  BEGIN TRANSACTION;
  INSERT dbo.PurchaseRequisition(RequisitionDate,MaterialId,Quantity,RequiredBy,RequestedBy,Remarks,CreatedBy) VALUES(@RequisitionDate,@MaterialId,@Quantity,@RequiredBy,@RequestedBy,NULLIF(@Remarks,N''),@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseRequisition',CONVERT(NVARCHAR(120),@ReturnId),N'Create',(SELECT @MaterialId AS materialId,@Quantity AS quantity FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT TRANSACTION;
  SET @Message=N'Purchase requisition created.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEREQUISITION_STATUS
 @Id BIGINT,@Status NVARCHAR(12),@UserId BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  IF @Status NOT IN(N'Approved',N'Rejected') THROW 50203,N'Requisition status transition is invalid.',1;
  BEGIN TRANSACTION;
  UPDATE dbo.PurchaseRequisition SET Status=@Status,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0 AND Status=N'Open';
  IF @@ROWCOUNT=0 THROW 50204,N'Only an open requisition can be approved or rejected.',1;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseRequisition',CONVERT(NVARCHAR(120),@Id),N'StatusChange',(SELECT @Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Requisition status updated.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PURCHASEREQUISITION_CONVERT
 @Id BIGINT,@SupplierId BIGINT,@Rate DECIMAL(18,4),@ExpectedDate DATE=NULL,@UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @MaterialId BIGINT,@Quantity DECIMAL(18,3),@OrderDate DATE;
  SELECT @MaterialId=MaterialId,@Quantity=Quantity,@OrderDate=RequisitionDate FROM dbo.PurchaseRequisition WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id AND IsDeleted=0 AND Status=N'Approved';
  IF @MaterialId IS NULL THROW 50205,N'Only an approved requisition can be converted.',1;
  IF NOT EXISTS(SELECT 1 FROM dbo.Supplier WHERE Id=@SupplierId AND IsDeleted=0 AND Status=N'Active') THROW 50206,N'Select an active supplier.',1;
  IF @Rate<0 THROW 50207,N'Purchase rate cannot be negative.',1;
  INSERT dbo.PurchaseOrder(OrderDate,SupplierId,MaterialId,RequisitionId,Quantity,Rate,ExpectedDate,CreatedBy) VALUES(@OrderDate,@SupplierId,@MaterialId,@Id,@Quantity,@Rate,@ExpectedDate,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  UPDATE dbo.PurchaseRequisition SET Status=N'Converted',UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id;
  INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PurchaseRequisition',CONVERT(NVARCHAR(120),@Id),N'ConvertToOrder',(SELECT @ReturnId AS purchaseOrderId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
  COMMIT; SET @Message=N'Approved requisition converted to a draft purchase order.'; SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; SET @ReturnId=NULL; SET @Message=ERROR_MESSAGE(); SET @IsSucceeded=0; END CATCH
END;
GO
