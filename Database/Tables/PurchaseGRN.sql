IF OBJECT_ID(N'dbo.PurchaseGRN',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PurchaseGRN
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PurchaseGRN PRIMARY KEY,
        ReceiptDate DATE NOT NULL,
        PurchaseOrderId BIGINT NOT NULL,
        ReceivedQuantity DECIMAL(18,3) NOT NULL,
        AcceptedQuantity DECIMAL(18,3) NOT NULL,
        QualityResult NVARCHAR(20) NOT NULL,
        ChallanNumber NVARCHAR(80) NULL,
        Remarks NVARCHAR(500) NULL,
        MovementId BIGINT NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PurchaseGRN_CreatedAt DEFAULT(SYSUTCDATETIME()),
        CONSTRAINT FK_PurchaseGRN_Order FOREIGN KEY(PurchaseOrderId) REFERENCES dbo.PurchaseOrder(Id),
        CONSTRAINT FK_PurchaseGRN_Movement FOREIGN KEY(MovementId) REFERENCES dbo.RawMaterialMovement(Id),
        CONSTRAINT CK_PurchaseGRN_Quantities CHECK(ReceivedQuantity>0 AND AcceptedQuantity>=0 AND AcceptedQuantity<=ReceivedQuantity),
        CONSTRAINT CK_PurchaseGRN_Result CHECK(QualityResult IN(N'Passed',N'Partly Accepted',N'Rejected'))
    );
    CREATE INDEX IX_PurchaseGRN_Order ON dbo.PurchaseGRN(PurchaseOrderId,ReceiptDate,Id);
END;
GO
