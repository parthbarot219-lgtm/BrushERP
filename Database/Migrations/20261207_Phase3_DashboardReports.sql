/* BrushERP Phase 3 additive dashboard/report/notification support */

CREATE OR ALTER PROCEDURE dbo.USP_ERPNOTIFICATION_GENERATE
 @UserId BIGINT=NULL,@GeneratedCount INT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRANSACTION;
  SET @GeneratedCount=0;

  INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
  SELECT N'Low Raw Material',CONCAT(N'Low raw stock · ',s.Name),CONCAT(s.Name,N' on hand is ',CONVERT(NVARCHAR(30),s.OnHandQuantity),N'; minimum is ',CONVERT(NVARCHAR(30),s.MinimumStock),N'.'),N'High',N'RawMaterialStock',s.MaterialId,@UserId
  FROM dbo.vw_RawMaterialStock s
  WHERE s.OnHandQuantity<s.MinimumStock AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Low Raw Material' AND n.ReferenceModule=N'RawMaterialStock' AND n.ReferenceId=s.MaterialId);
  SET @GeneratedCount+=@@ROWCOUNT;

  INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
  SELECT N'Low Finished Goods',CONCAT(N'Low finished stock · ',s.Name),CONCAT(s.Name,N' available quantity is ',CONVERT(NVARCHAR(30),s.AvailableQuantity),N'; minimum is ',CONVERT(NVARCHAR(30),s.MinimumStock),N'.'),N'High',N'FinishedGoodsStock',s.ProductId,@UserId
  FROM dbo.vw_FinishedGoodsStock s
  WHERE s.AvailableQuantity<s.MinimumStock AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Low Finished Goods' AND n.ReferenceModule=N'FinishedGoodsStock' AND n.ReferenceId=s.ProductId);
  SET @GeneratedCount+=@@ROWCOUNT;

  IF OBJECT_ID(N'dbo.ProductionOrder',N'U') IS NOT NULL
  BEGIN
   INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
   SELECT N'Pending Production',CONCAT(N'Pending production · PO-',o.Id),CONCAT(N'Production order is ',o.Status,N'.'),N'Medium',N'ProductionOrder',o.Id,@UserId
   FROM dbo.ProductionOrder o
   WHERE o.IsDeleted=0 AND o.Status IN(N'Draft',N'Material Pending',N'Ready for Production',N'In Progress',N'Quality Checking')
     AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Pending Production' AND n.ReferenceModule=N'ProductionOrder' AND n.ReferenceId=o.Id);
   SET @GeneratedCount+=@@ROWCOUNT;
  END

  IF OBJECT_ID(N'dbo.QualityInspection',N'U') IS NOT NULL
  BEGIN
   INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
   SELECT N'Pending QC',CONCAT(N'Pending QC · PO-',q.ProductionOrderId),CONCAT(N'Production quantity ',CONVERT(NVARCHAR(30),q.ReworkQuantity),N' requires QC/rework follow-up.'),N'Medium',N'QualityInspection',q.Id,@UserId
   FROM dbo.QualityInspection q
   WHERE q.ReworkQuantity>COALESCE((SELECT SUM(r.ReworkedOkQuantity+r.FailedQuantity) FROM dbo.ReworkEntry r WHERE r.QualityInspectionId=q.Id),0)
     AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Pending QC' AND n.ReferenceModule=N'QualityInspection' AND n.ReferenceId=q.Id);
   SET @GeneratedCount+=@@ROWCOUNT;
  END

  IF OBJECT_ID(N'dbo.SalesInvoice',N'U') IS NOT NULL
  BEGIN
   INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
   SELECT N'Pending Dispatch',CONCAT(N'Pending dispatch · ',i.InvoiceNumber),CONCAT(N'Invoice balance is ₹',CONVERT(NVARCHAR(30),i.BalanceAmount),N'.'),N'Medium',N'SalesInvoice',i.Id,@UserId
   FROM dbo.SalesInvoice i
   WHERE i.BalanceAmount>0 AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Pending Dispatch' AND n.ReferenceModule=N'SalesInvoice' AND n.ReferenceId=i.Id);
   SET @GeneratedCount+=@@ROWCOUNT;
  END

  IF OBJECT_ID(N'dbo.DealerCustomer',N'U') IS NOT NULL
  BEGIN
   INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
   SELECT N'Dealer Outstanding',CONCAT(N'Dealer outstanding · ',c.BusinessName),CONCAT(N'Credit limit ₹',CONVERT(NVARCHAR(30),c.CreditLimit),N'; outstanding ₹',CONVERT(NVARCHAR(30),COALESCE(c.OpeningBalance,0)+COALESCE((SELECT SUM(i.BalanceAmount) FROM dbo.SalesInvoice i WHERE i.CustomerId=c.Id),0))),N'Medium',N'DealerCustomer',c.Id,@UserId
   FROM dbo.DealerCustomer c
   WHERE c.IsDeleted=0 AND COALESCE(c.OpeningBalance,0)+COALESCE((SELECT SUM(i.BalanceAmount) FROM dbo.SalesInvoice i WHERE i.CustomerId=c.Id),0)>0
     AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Dealer Outstanding' AND n.ReferenceModule=N'DealerCustomer' AND n.ReferenceId=c.Id);
   SET @GeneratedCount+=@@ROWCOUNT;
  END

  IF OBJECT_ID(N'dbo.Supplier',N'U') IS NOT NULL
  BEGIN
   INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
   SELECT N'Supplier Outstanding',CONCAT(N'Supplier outstanding · ',s.Name),CONCAT(N'Outstanding balance is ₹',CONVERT(NVARCHAR(30),COALESCE(s.OpeningBalance,0)+COALESCE((SELECT SUM(i.TotalAmount) FROM dbo.PurchaseInvoice i JOIN dbo.PurchaseOrder o ON o.Id=i.PurchaseOrderId WHERE o.SupplierId=s.Id),0)-COALESCE((SELECT SUM(p.Amount) FROM dbo.SupplierPayment p WHERE p.SupplierId=s.Id),0)-COALESCE((SELECT SUM(r.DebitAmount) FROM dbo.PurchaseReturn r JOIN dbo.PurchaseOrder o ON o.Id=r.PurchaseOrderId WHERE o.SupplierId=s.Id),0))),N'Medium',N'Supplier',s.Id,@UserId
   FROM dbo.Supplier s
   WHERE s.IsDeleted=0
     AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Supplier Outstanding' AND n.ReferenceModule=N'Supplier' AND n.ReferenceId=s.Id);
   SET @GeneratedCount+=@@ROWCOUNT;
  END

  IF OBJECT_ID(N'dbo.DealerCustomer',N'U') IS NOT NULL
  BEGIN
   INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
   SELECT N'Credit Limit',CONCAT(N'Credit limit · ',c.BusinessName),CONCAT(N'Outstanding ₹',CONVERT(NVARCHAR(30),COALESCE(c.OpeningBalance,0)+COALESCE((SELECT SUM(i.BalanceAmount) FROM dbo.SalesInvoice i WHERE i.CustomerId=c.Id),0)),N'; limit ₹',CONVERT(NVARCHAR(30),c.CreditLimit),N'.'),N'High',N'DealerCustomer',c.Id,@UserId
   FROM dbo.DealerCustomer c
   WHERE c.CreditLimit>0 AND COALESCE(c.OpeningBalance,0)+COALESCE((SELECT SUM(i.BalanceAmount) FROM dbo.SalesInvoice i WHERE i.CustomerId=c.Id),0)>=c.CreditLimit
     AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Credit Limit' AND n.ReferenceModule=N'DealerCustomer' AND n.ReferenceId=c.Id);
   SET @GeneratedCount+=@@ROWCOUNT;
  END

  INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
  SELECT N'Payment Due',CONCAT(N'Payment due · ',c.BusinessName),CONCAT(N'Promised payment of ₹',CONVERT(NVARCHAR(30),f.PromisedAmount),N' was due on ',CONVERT(NVARCHAR(20),f.PromisedDate,103),N'.'),N'Medium',N'PaymentFollowUp',f.Id,@UserId
  FROM dbo.PaymentFollowUp f JOIN dbo.DealerCustomer c ON c.Id=f.CustomerId
  WHERE f.Status=N'Open' AND f.PromisedDate<CONVERT(DATE,GETUTCDATE())
    AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n WHERE n.Status=N'Open' AND n.Category=N'Payment Due' AND n.ReferenceModule=N'PaymentFollowUp' AND n.ReferenceId=f.Id);
  SET @GeneratedCount+=@@ROWCOUNT;

  COMMIT TRANSACTION;
  SET @Message=CONCAT(N'Generated ',@GeneratedCount,N' notification(s).');SET @IsSucceeded=1;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
  SET @GeneratedCount=0;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;
 END CATCH
END;
GO
