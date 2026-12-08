/*
 * Stored-procedure equivalents for inline Dapper and dynamic SQL calls.
 * Scripts are additive and preserve existing API contracts.
 */

CREATE OR ALTER PROCEDURE dbo.USP_SALES_PRICE_RESOLVE
 @CustomerId BIGINT,
 @ProductId BIGINT,
 @PriceDate DATE,
 @ResolvedRate DECIMAL(18,4) OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResolvedRate=COALESCE(
  (SELECT TOP 1 d.Rate FROM dbo.DealerPriceList d
   WHERE d.CustomerId=@CustomerId AND d.ProductId=@ProductId AND d.Status=N'Active' AND d.IsDeleted=0
     AND d.ValidFrom<=@PriceDate AND d.ValidUntil>=@PriceDate
   ORDER BY d.ValidFrom DESC,d.Id DESC),
  (SELECT CASE WHEN c.Category=N'Distributor' THEN p.DistributorPrice WHEN c.Category=N'Retail' THEN p.RetailPrice ELSE p.DealerPrice
   FROM dbo.DealerCustomer c JOIN dbo.FinishedProduct p ON p.Id=@ProductId
   WHERE c.Id=@CustomerId),
  (SELECT p.StandardPrice FROM dbo.FinishedProduct p WHERE p.Id=@ProductId));
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_SALES_PRICE_RESOLVE_JSON
 @CustomerId BIGINT,@ProductId BIGINT,@PriceDate DATE,
 @ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Rate DECIMAL(18,4),@Source NVARCHAR(40);
 SET @Rate=(SELECT TOP 1 d.Rate FROM dbo.DealerPriceList d WHERE d.CustomerId=@CustomerId AND d.ProductId=@ProductId AND d.Status=N'Active' AND d.IsDeleted=0 AND d.ValidFrom<=@PriceDate AND d.ValidUntil>=@PriceDate ORDER BY d.ValidFrom DESC,d.Id DESC);
 IF @Rate IS NOT NULL SET @Source=N'Dealer effective price';
 ELSE
 BEGIN
  SELECT @Rate=CASE WHEN c.Category=N'Distributor' THEN p.DistributorPrice WHEN c.Category=N'Retail' THEN p.RetailPrice ELSE p.DealerPrice END,@Source=CASE WHEN c.Category=N'Distributor' THEN N'Category - Distributor' WHEN c.Category=N'Retail' THEN N'Category - Retail' ELSE N'Category - Dealer' END FROM dbo.DealerCustomer c JOIN dbo.FinishedProduct p ON p.Id=@ProductId WHERE c.Id=@CustomerId;
  IF @Rate IS NULL OR @Rate=0 SELECT @Rate=StandardPrice,@Source=N'Standard price' FROM dbo.FinishedProduct WHERE Id=@ProductId;
 END
 SET @ResultJson=(SELECT @CustomerId AS customerId,@ProductId AS productId,COALESCE(@Rate,0) AS rate,@Source AS source FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 SET @Message=N'Sales price resolved.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_GSTREGISTRATION_LIST
 @PageSize INT,@PageNo INT,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END,@PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.GstRegistration;
 SET @ResultJson=(SELECT Id AS id,Gstin AS gstin,LegalName AS legalName,TradeName AS tradeName,State AS state,RegistrationType AS registrationType,RegistrationDate AS registrationDate,FilingFrequency AS filingFrequency,Address AS address,Status AS status FROM dbo.GstRegistration ORDER BY Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'GST registrations loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_GSTREGISTRATION_INSERT
 @Gstin NVARCHAR(30),@LegalName NVARCHAR(200),@TradeName NVARCHAR(200),@State NVARCHAR(100),@RegistrationType NVARCHAR(30),@RegistrationDate DATE,@FilingFrequency NVARCHAR(30),@Address NVARCHAR(500),@Status NVARCHAR(20),@UserId BIGINT,
 @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  INSERT dbo.GstRegistration(Gstin,LegalName,TradeName,State,RegistrationType,RegistrationDate,FilingFrequency,Address,Status,CreatedBy)
  OUTPUT INSERTED.Id VALUES(@Gstin,@LegalName,@TradeName,@State,@RegistrationType,@RegistrationDate,@FilingFrequency,@Address,@Status,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());SET @Message=N'GST registration saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_GSTRATE_LIST
 @PageSize INT,@PageNo INT,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END,@PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.GstRate;
 SET @ResultJson=(SELECT Id AS id,Rate AS rate,Description AS description,Status AS status FROM dbo.GstRate ORDER BY Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'GST rates loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_GSTRATE_INSERT
 @Rate DECIMAL(5,2),@Description NVARCHAR(200),@Status NVARCHAR(20),@UserId BIGINT,
 @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  INSERT dbo.GstRate(Rate,Description,Status,CreatedBy) OUTPUT INSERTED.Id VALUES(@Rate,@Description,@Status,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());SET @Message=N'GST rate saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_HSNMASTER_LIST
 @PageSize INT,@PageNo INT,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END,@PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.HsnMaster;
 SET @ResultJson=(SELECT Id AS id,Hsn AS hsn,Description AS description,GstRate AS gstRate,Uqc AS uqc FROM dbo.HsnMaster ORDER BY Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'HSN masters loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_HSNMASTER_INSERT
 @Hsn NVARCHAR(20),@Description NVARCHAR(200),@GstRate DECIMAL(5,2),@Uqc NVARCHAR(20),@UserId BIGINT,
 @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  INSERT dbo.HsnMaster(Hsn,Description,GstRate,Uqc,CreatedBy) OUTPUT INSERTED.Id VALUES(@Hsn,@Description,@GstRate,@Uqc,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());SET @Message=N'HSN master saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_OTHERGSTENTRY_LIST
 @PageSize INT,@PageNo INT,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END,@PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.OtherGstEntry;
 SET @ResultJson=(SELECT Id AS id,EntryDate AS entryDate,EntryType AS entryType,Party AS party,Gstin AS gstin,Taxable AS taxable,GstPct AS gstPct,TaxType AS taxType,Remarks AS remarks FROM dbo.OtherGstEntry ORDER BY EntryDate DESC,Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Other GST entries loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_OTHERGSTENTRY_INSERT
 @EntryDate DATE,@EntryType NVARCHAR(30),@Party NVARCHAR(160),@Gstin NVARCHAR(30),@Taxable DECIMAL(18,2),@GstPct DECIMAL(5,2),@TaxType NVARCHAR(20),@Remarks NVARCHAR(500),@UserId BIGINT,
 @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  INSERT dbo.OtherGstEntry(EntryDate,EntryType,Party,Gstin,Taxable,GstPct,TaxType,Remarks,CreatedBy) OUTPUT INSERTED.Id VALUES(@EntryDate,@EntryType,@Party,@Gstin,@Taxable,@GstPct,@TaxType,@Remarks,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());SET @Message=N'Other GST entry saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_BARCODESCANLOG_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N''),@PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END,@PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.BarcodeScanLog;
 SET @ResultJson=(SELECT TOP (@PageSize) Id AS id,ScanDate AS scanDate,ProductId AS productId,Barcode AS barcode,Action AS action,Quantity AS quantity,Reference AS reference,UserId AS userId FROM dbo.BarcodeScanLog WHERE @SearchValue IS NULL OR Barcode LIKE N'%'+@SearchValue+N'%' OR Action LIKE N'%'+@SearchValue+N'%' OR Reference LIKE N'%'+@SearchValue+N'%' ORDER BY ScanDate DESC,Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Barcode scan logs loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_BARCODESCANLOG_INSERT
 @ScanDate DATETIME2,@ProductId BIGINT,@Barcode NVARCHAR(100),@Action NVARCHAR(30),@Quantity DECIMAL(18,3),@Reference NVARCHAR(200),@UserId BIGINT,
 @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  INSERT dbo.BarcodeScanLog(ScanDate,ProductId,Barcode,Action,Quantity,Reference,UserId) OUTPUT INSERTED.Id VALUES(@ScanDate,@ProductId,@Barcode,@Action,@Quantity,@Reference,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());SET @Message=N'Barcode scan logged.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_BARCODEREGISTER_LIST
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N''),@PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END,@PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.BarcodeRegister;
 SET @ResultJson=(SELECT TOP (@PageSize) Id AS id,Kind AS kind,Item AS item,Barcode AS barcode,Remarks AS remarks,CreatedAt AS createdAt FROM dbo.BarcodeRegister WHERE @SearchValue IS NULL OR Item LIKE N'%'+@SearchValue+N'%' OR Barcode LIKE N'%'+@SearchValue+N'%' ORDER BY Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Barcode register loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_BARCODEREGISTER_INSERT
 @Kind NVARCHAR(30),@Item NVARCHAR(200),@Barcode NVARCHAR(100),@Remarks NVARCHAR(500),@UserId BIGINT,
 @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  INSERT dbo.BarcodeRegister(Kind,Item,Barcode,Remarks,CreatedBy) OUTPUT INSERTED.Id VALUES(@Kind,@Item,@Barcode,@Remarks,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());SET @Message=N'Barcode registered.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_MODULE_PERMISSION_CHECK
 @Role NVARCHAR(100),@ModuleKey NVARCHAR(100),@Permission NVARCHAR(20),
 @Allowed BIT OUTPUT,@IsAdmin BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @IsAdmin=IsAdmin FROM dbo.RoleDefinition WHERE Name=@Role AND IsActive=1 AND IsDeleted=0;
 SET @IsAdmin=COALESCE(@IsAdmin,0);SET @Allowed=0;
 IF @IsAdmin=1 SET @Allowed=1;
 ELSE IF @Permission=N'CanView' SELECT @Allowed=COALESCE(CanView,0) FROM dbo.RoleDefinition r JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Name=@Role AND r.IsActive=1 AND r.IsDeleted=0 AND p.ModuleKey=@ModuleKey;
 ELSE IF @Permission=N'CanAdd' SELECT @Allowed=COALESCE(CanAdd,0) FROM dbo.RoleDefinition r JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Name=@Role AND r.IsActive=1 AND r.IsDeleted=0 AND p.ModuleKey=@ModuleKey;
 ELSE IF @Permission=N'CanEdit' SELECT @Allowed=COALESCE(CanEdit,0) FROM dbo.RoleDefinition r JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Name=@Role AND r.IsActive=1 AND r.IsDeleted=0 AND p.ModuleKey=@ModuleKey;
 ELSE IF @Permission=N'CanDelete' SELECT @Allowed=COALESCE(CanDelete,0) FROM dbo.RoleDefinition r JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Name=@Role AND r.IsActive=1 AND r.IsDeleted=0 AND p.ModuleKey=@ModuleKey;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ACCOUNTINGVOUCHER_REVERSE
 @Id BIGINT,@UserId BIGINT,
 @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  DECLARE @VoucherType NVARCHAR(30),@DebitAccountId BIGINT,@CreditAccountId BIGINT,@Amount DECIMAL(18,2),@PartyType NVARCHAR(30),@CustomerId BIGINT,@SupplierId BIGINT,@PartySide NVARCHAR(20),@Narration NVARCHAR(500),@Reference NVARCHAR(100),@IsReversed BIT;
  SELECT @VoucherType=VoucherType,@DebitAccountId=DebitAccountId,@CreditAccountId=CreditAccountId,@Amount=Amount,@PartyType=PartyType,@CustomerId=CustomerId,@SupplierId=SupplierId,@PartySide=PartySide,@Narration=Narration,@Reference=Reference,@IsReversed=IsReversed FROM dbo.AccountingVoucher WHERE Id=@Id;
  IF @VoucherType IS NULL THROW 51001,N'Voucher not found.',1;
  IF @IsReversed=1 THROW 51002,N'Voucher is already reversed.',1;
  INSERT dbo.AccountingVoucher(VoucherDate,VoucherType,DebitAccountId,CreditAccountId,Amount,PartyType,CustomerId,SupplierId,PartySide,Narration,Reference,OriginalVoucherId,CreatedBy)
  OUTPUT INSERTED.Id VALUES(CAST(SYSUTCDATETIME() AS date),CASE WHEN @VoucherType IN(N'Sales',N'Debit Note') THEN N'Debit Note' WHEN @VoucherType IN(N'Purchase',N'Credit Note') THEN N'Credit Note' ELSE N'Journal' END,@DebitAccountId,@CreditAccountId,@Amount,@PartyType,@CustomerId,@SupplierId,@PartySide,N'Reversal of voucher '+CONVERT(NVARCHAR(20),@Id),N'REV-'+CONVERT(NVARCHAR(20),@Id),@Id,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  UPDATE dbo.AccountingVoucher SET IsReversed=1,ReversalVoucherId=@ReturnId WHERE Id=@Id;
  COMMIT TRANSACTION;SET @Message=N'Voucher reversed with an opposite linked voucher.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH
  IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
  SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;
 END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_WORKER_PAYROLL_INLINE
 @FromDate DATE=NULL,@ToDate DATE=NULL,
 @ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResultJson=(SELECT w.Id AS workerId,w.Name AS workerName,w.PayType AS payType,w.MonthlySalary AS monthlySalary,w.PieceRate AS pieceRate,
  COALESCE(att.AttendanceDays,0) AS attendanceDays,COALESCE(att.OvertimeHours,0) AS overtimeHours,COALESCE(piece.PieceQuantity,0) AS pieceQuantity,
  CASE WHEN w.PayType=N'Fixed Salary' THEN ROUND(w.MonthlySalary/26.0*(COALESCE(att.AttendanceDays,0))+w.MonthlySalary/26.0/8.0*COALESCE(att.OvertimeHours,0),2)
       ELSE ROUND(w.PieceRate*COALESCE(piece.PieceQuantity,0),2) END AS earned,
  COALESCE(pay.AdvancePaid,0)+COALESCE(pay.OtherPaid,0) AS paid,
  CASE WHEN w.PayType=N'Fixed Salary' THEN ROUND(w.MonthlySalary/26.0*(COALESCE(att.AttendanceDays,0))+w.MonthlySalary/26.0/8.0*COALESCE(att.OvertimeHours,0),2)-COALESCE(pay.AdvancePaid,0)-COALESCE(pay.OtherPaid,0)
       ELSE ROUND(w.PieceRate*COALESCE(piece.PieceQuantity,0),2)-COALESCE(pay.AdvancePaid,0)-COALESCE(pay.OtherPaid,0) END AS pending
 FROM dbo.Worker w
 OUTER APPLY(SELECT SUM(CASE WHEN a.AttendanceStatus=N'Present' OR a.AttendanceStatus=N'Paid Leave' THEN 1.0 WHEN a.AttendanceStatus=N'Half Day' THEN 0.5 ELSE 0 END) AS AttendanceDays,SUM(COALESCE(a.OverTimeHours,0)) AS OvertimeHours FROM dbo.WorkerAttendance a WHERE a.WorkerId=w.Id AND a.IsDeleted=0 AND (@FromDate IS NULL OR a.AttendanceDate>=@FromDate) AND (@ToDate IS NULL OR a.AttendanceDate<=@ToDate)) att
 OUTER APPLY(SELECT SUM(pe.AcceptedQuantity) AS PieceQuantity FROM dbo.ProductionEntry pe WHERE pe.WorkerId=w.Id AND (@FromDate IS NULL OR pe.EntryDate>=@FromDate) AND (@ToDate IS NULL OR pe.EntryDate<=@ToDate)) piece
 OUTER APPLY(SELECT SUM(CASE WHEN p.PaymentType=N'Advance' THEN p.Amount ELSE 0 END) AS AdvancePaid,SUM(CASE WHEN p.PaymentType<>N'Advance' THEN p.Amount ELSE 0 END) AS OtherPaid FROM dbo.WorkerPayment p WHERE p.WorkerId=w.Id AND p.IsDeleted=0 AND (@FromDate IS NULL OR p.PaymentDate>=@FromDate) AND (@ToDate IS NULL OR p.PaymentDate<=@ToDate)) pay
 WHERE w.IsDeleted=0 ORDER BY w.Name FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Worker payroll calculated.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ROLE_LIST
 @ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResultJson=(SELECT Id AS id,Name AS name,IsAdmin AS isAdmin,IsActive AS isActive FROM dbo.RoleDefinition WHERE IsDeleted=0 ORDER BY CASE WHEN IsAdmin=1 THEN 0 ELSE 1 END,Name FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Roles loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ROLE_CREATE
 @Name NVARCHAR(100),@UserId BIGINT,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  IF @Name=N'' OR @Name IS NULL THROW 51101,N'Admin and Owner are protected roles.',1;
  IF EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE Name=@Name) THROW 51102,N'A role with this name already exists.',1;
  INSERT dbo.RoleDefinition(Name,IsAdmin,IsActive,CreatedBy) OUTPUT INSERTED.Id VALUES(@Name,0,1,@UserId);
  SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
  INSERT dbo.RoleModulePermission(RoleId,ModuleKey,CanView,CanAdd,CanEdit,CanDelete,CanPrint,CanExport)
  SELECT @ReturnId,ModuleKey,0,0,0,0,0,0 FROM (VALUES (N'dashboard'),(N'company'),(N'raw-material-master'),(N'finished-product-master'),(N'suppliers'),(N'dealers-customers'),(N'workers'),(N'chart-of-accounts'),(N'raw-material-stock'),(N'physical-verification'),(N'finished-goods'),(N'barcodes'),(N'barcode-management'),(N'purchase-requisition'),(N'purchase'),(N'grn'),(N'purchase-invoice'),(N'purchase-return'),(N'supplier-payment'),(N'bom'),(N'production'),(N'job-cards'),(N'material-issue'),(N'production-entry'),(N'quality-control'),(N'quality-checkpoint'),(N'rework'),(N'packaging-configuration'),(N'packaging-bom'),(N'packing-entry'),(N'attendance'),(N'worker-payments'),(N'sales-quotation'),(N'sales-order'),(N'sales-invoice'),(N'pos'),(N'dispatch'),(N'delivery-challan'),(N'receipt'),(N'sales-return'),(N'dealer-price-list'),(N'payment-follow-up'),(N'dealer-portal'),(N'vouchers'),(N'ledger'),(N'trial-balance'),(N'cash-book'),(N'bank-book'),(N'financial-statements'),(N'gst'),(N'gst-maintenance'),(N'expenses'),(N'reports'),(N'users-roles'),(N'notifications'),(N'backup-audit')) m(ModuleKey);
  SET @Message=N'Role created.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ROLE_UPDATE
 @Id BIGINT,@Name NVARCHAR(100),@IsActive BIT,@UserId BIGINT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  DECLARE @OldName NVARCHAR(100),@IsAdmin BIT;
  SELECT @OldName=Name,@IsAdmin=IsAdmin FROM dbo.RoleDefinition WHERE Id=@Id AND IsDeleted=0;
  IF @OldName IS NULL THROW 51201,N'Role not found.',1;
  IF @IsAdmin=1 THROW 51202,N'Admin role cannot be renamed or deactivated.',1;
  IF @Name=N'' THROW 51203,N'Role name is required.',1;
  IF EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE Name=@Name AND Id<>@Id) THROW 51204,N'A role with this name already exists.',1;
  UPDATE dbo.RoleDefinition SET Name=@Name,IsActive=@IsActive,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id;
  UPDATE dbo.AppUser SET Role=@Name,Status=CASE WHEN @IsActive=1 THEN Status ELSE N'Inactive' END,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Role=@OldName AND IsDeleted=0;
  SET @Message=N'Role updated.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ROLE_PERMISSION_GET
 @RoleId BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE Id=@RoleId AND IsDeleted=0)
 BEGIN SET @ResultJson=N'null';SET @Message=N'Role not found.';SET @IsSucceeded=0;RETURN;END;
 SET @ResultJson=(SELECT @RoleId AS roleId,Name AS roleName,IsAdmin AS isAdmin,p.ModuleKey AS moduleKey,p.CanView AS canView,p.CanAdd AS canAdd,p.CanEdit AS canEdit,p.CanDelete AS canDelete,p.CanPrint AS canPrint,p.CanExport AS canExport FROM dbo.RoleDefinition r LEFT JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Id=@RoleId ORDER BY p.ModuleKey FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Role permissions loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ROLE_PERMISSION_UPDATE
 @RoleId BIGINT,@PermissionsJson NVARCHAR(MAX),@UserId BIGINT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 BEGIN TRY
  DECLARE @Name NVARCHAR(100),@IsAdmin BIT;
  SELECT @Name=Name,@IsAdmin=IsAdmin FROM dbo.RoleDefinition WHERE Id=@RoleId AND IsDeleted=0;
  IF @Name IS NULL THROW 51301,N'Role not found.',1;
  IF @IsAdmin=1 THROW 51302,N'Admin permissions cannot be restricted.',1;
  BEGIN TRANSACTION;
  ;WITH P AS (SELECT * FROM OPENJSON(@PermissionsJson) WITH(ModuleKey NVARCHAR(100) '$.moduleKey',CanView BIT '$.canView',CanAdd BIT '$.canAdd',CanEdit BIT '$.canEdit',CanDelete BIT '$.canDelete',CanPrint BIT '$.canPrint',CanExport BIT '$.canExport'))
  MERGE dbo.RoleModulePermission WITH (HOLDLOCK) AS target
  USING (SELECT ModuleKey,CAST(CanView AS BIT) ViewBit,CASE WHEN CanView=1 THEN CanAdd ELSE 0 END AddBit,CASE WHEN CanView=1 THEN CanEdit ELSE 0 END EditBit,CASE WHEN CanView=1 THEN CanDelete ELSE 0 END DeleteBit,CASE WHEN CanView=1 THEN CanPrint ELSE 0 END PrintBit,CASE WHEN CanView=1 THEN CanExport ELSE 0 END ExportBit FROM P) AS source
  ON target.RoleId=@RoleId AND target.ModuleKey=source.ModuleKey
  WHEN MATCHED THEN UPDATE SET CanView=source.ViewBit,CanAdd=source.AddBit,CanEdit=source.EditBit,CanDelete=source.DeleteBit,CanPrint=source.PrintBit,CanExport=source.ExportBit
  WHEN NOT MATCHED THEN INSERT(RoleId,ModuleKey,CanView,CanAdd,CanEdit,CanDelete,CanPrint,CanExport) VALUES(@RoleId,source.ModuleKey,source.ViewBit,source.AddBit,source.EditBit,source.DeleteBit,source.PrintBit,source.ExportBit);
  COMMIT TRANSACTION;SET @Message=N'Role permissions saved.';SET @IsSucceeded=1;
 END TRY BEGIN CATCH IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ROLE_MY_PERMISSIONS
 @RoleName NVARCHAR(100),@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @IsAdmin BIT=0;
 IF @RoleName IN(N'Owner',N'Admin') SET @IsAdmin=1 ELSE SELECT @IsAdmin=COALESCE(IsAdmin,0) FROM dbo.RoleDefinition WHERE Name=@RoleName AND IsActive=1 AND IsDeleted=0;
 IF @IsAdmin=1 SET @ResultJson=(SELECT ModuleKey AS moduleKey,1 AS canView,1 AS canAdd,1 AS canEdit,1 AS canDelete,1 AS canPrint,1 AS canExport FROM (VALUES(N'dashboard'),(N'company'),(N'raw-material-master'),(N'finished-product-master'),(N'suppliers'),(N'dealers-customers'),(N'workers'),(N'chart-of-accounts'),(N'raw-material-stock'),(N'physical-verification'),(N'finished-goods'),(N'barcodes'),(N'purchase-requisition'),(N'purchase'),(N'grn'),(N'purchase-invoice'),(N'purchase-return'),(N'supplier-payment'),(N'bom'),(N'production'),(N'job-cards'),(N'material-issue'),(N'production-entry'),(N'quality-control'),(N'quality-checkpoint'),(N'rework'),(N'packaging-configuration'),(N'packaging-bom'),(N'packing-entry'),(N'attendance'),(N'worker-payments'),(N'sales-quotation'),(N'sales-order'),(N'sales-invoice'),(N'pos'),(N'dispatch'),(N'receipt'),(N'sales-return'),(N'dealer-price-list'),(N'payment-follow-up'),(N'dealer-portal'),(N'vouchers'),(N'ledger'),(N'trial-balance'),(N'cash-book'),(N'bank-book'),(N'financial-statements'),(N'gst'),(N'gst-maintenance'),(N'expenses'),(N'reports'),(N'users-roles'),(N'notifications'),(N'backup-audit')) m(ModuleKey) FOR JSON PATH)
 ELSE SET @ResultJson=(SELECT p.ModuleKey AS moduleKey,p.CanView AS canView,p.CanAdd AS canAdd,p.CanEdit AS canEdit,p.CanDelete AS canDelete,p.CanPrint AS canPrint,p.CanExport AS canExport FROM dbo.RoleDefinition r JOIN dbo.RoleModulePermission p ON p.RoleId=r.Id WHERE r.Name=@RoleName AND r.IsActive=1 AND r.IsDeleted=0 FOR JSON PATH);
 SET @ResultJson=(SELECT @IsAdmin AS isAdmin,JSON_QUERY(COALESCE(@ResultJson,N'[]')) AS permissions FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 SET @Message=N'Permissions loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ROLE_PRESET_LIST
 @ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SET @ResultJson=(SELECT PresetName AS presetName,ModuleKey AS moduleKey,CanView AS canView,CanAdd AS canAdd,CanEdit AS canEdit,CanDelete AS canDelete,CanPrint AS canPrint,CanExport AS canExport FROM dbo.RolePreset ORDER BY PresetName,ModuleKey FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Role presets loaded.';SET @IsSucceeded=1;
END;
GO
