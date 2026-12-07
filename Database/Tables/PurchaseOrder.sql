IF OBJECT_ID(N'dbo.PurchaseOrder',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PurchaseOrder
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PurchaseOrder PRIMARY KEY,
        OrderDate DATE NOT NULL,
        SupplierId BIGINT NOT NULL,
        MaterialId BIGINT NOT NULL,
        RequisitionId BIGINT NULL,
        Quantity DECIMAL(18,3) NOT NULL,
        Rate DECIMAL(18,4) NOT NULL,
        ExpectedDate DATE NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_PurchaseOrder_Status DEFAULT(N'Draft'),
        Remarks NVARCHAR(500) NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PurchaseOrder_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        IsDeleted BIT NOT NULL CONSTRAINT DF_PurchaseOrder_IsDeleted DEFAULT(0),
        CONSTRAINT FK_PurchaseOrder_Supplier FOREIGN KEY(SupplierId) REFERENCES dbo.Supplier(Id),
        CONSTRAINT FK_PurchaseOrder_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
        CONSTRAINT FK_PurchaseOrder_Requisition FOREIGN KEY(RequisitionId) REFERENCES dbo.PurchaseRequisition(Id),
        CONSTRAINT CK_PurchaseOrder_QuantityRate CHECK(Quantity>0 AND Rate>=0),
        CONSTRAINT CK_PurchaseOrder_Status CHECK(Status IN(N'Draft',N'Approved',N'Cancelled'))
    );
    CREATE INDEX IX_PurchaseOrder_StatusDate ON dbo.PurchaseOrder(Status,OrderDate DESC,Id DESC) WHERE IsDeleted=0;
    CREATE INDEX IX_PurchaseOrder_Supplier ON dbo.PurchaseOrder(SupplierId,OrderDate DESC) WHERE IsDeleted=0;
END;
GO
