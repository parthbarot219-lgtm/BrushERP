CREATE OR ALTER PROCEDURE dbo.USP_ERPNOTIFICATION_GENERATE
    @UserId BIGINT=NULL,@GeneratedCount INT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        SET @GeneratedCount=0;

        INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
        SELECT N'Stock',CONCAT(N'Low raw stock · ',s.Name),
               CONCAT(s.Name,N' on hand is ',CONVERT(NVARCHAR(30),s.OnHandQuantity),N'; minimum stock is ',CONVERT(NVARCHAR(30),s.MinimumStock),N'.'),
               N'High',N'RawMaterialStock',s.MaterialId,@UserId
        FROM dbo.vw_RawMaterialStock s
        WHERE s.OnHandQuantity<s.MinimumStock
          AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n
                         WHERE n.Status=N'Open' AND n.ReferenceModule=N'RawMaterialStock' AND n.ReferenceId=s.MaterialId);
        SET @GeneratedCount=@GeneratedCount+@@ROWCOUNT;

        INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
        SELECT N'Stock',CONCAT(N'Low finished stock · ',s.Name),
               CONCAT(s.Name,N' available quantity is ',CONVERT(NVARCHAR(30),s.AvailableQuantity),N'; minimum stock is ',CONVERT(NVARCHAR(30),s.MinimumStock),N'.'),
               N'High',N'FinishedGoodsStock',s.ProductId,@UserId
        FROM dbo.vw_FinishedGoodsStock s
        WHERE s.AvailableQuantity<s.MinimumStock
          AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n
                         WHERE n.Status=N'Open' AND n.ReferenceModule=N'FinishedGoodsStock' AND n.ReferenceId=s.ProductId);
        SET @GeneratedCount=@GeneratedCount+@@ROWCOUNT;

        INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
        SELECT N'Collection',CONCAT(N'Overdue payment promise · ',c.BusinessName),
               CONCAT(N'Promised payment of ₹',CONVERT(NVARCHAR(30),f.PromisedAmount),
                      N' was due on ',CONVERT(NVARCHAR(20),f.PromisedDate,103),N'.'),
               N'Medium',N'PaymentFollowUp',f.Id,@UserId
        FROM dbo.PaymentFollowUp f
        JOIN dbo.DealerCustomer c ON c.Id=f.CustomerId
        WHERE f.Status=N'Open' AND f.PromisedDate<CONVERT(DATE,GETUTCDATE())
          AND NOT EXISTS(SELECT 1 FROM dbo.ERPNotification n
                         WHERE n.Status=N'Open' AND n.ReferenceModule=N'PaymentFollowUp' AND n.ReferenceId=f.Id);
        SET @GeneratedCount=@GeneratedCount+@@ROWCOUNT;

        COMMIT TRANSACTION;
        SET @Message=CONCAT(N'Generated ',@GeneratedCount,N' notification(s).');
        SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @GeneratedCount=0;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;
    END CATCH
END;
GO
