IF OBJECT_ID(N'dbo.PurchaseRequisition',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PurchaseRequisition
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PurchaseRequisition PRIMARY KEY,
        RequisitionDate DATE NOT NULL,
        MaterialId BIGINT NOT NULL,
        Quantity DECIMAL(18,3) NOT NULL,
        RequiredBy DATE NULL,
        RequestedBy NVARCHAR(120) NOT NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_PurchaseRequisition_Status DEFAULT(N'Open'),
        Remarks NVARCHAR(500) NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PurchaseRequisition_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        IsDeleted BIT NOT NULL CONSTRAINT DF_PurchaseRequisition_IsDeleted DEFAULT(0),
        CONSTRAINT FK_PurchaseRequisition_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
        CONSTRAINT CK_PurchaseRequisition_Quantity CHECK(Quantity>0),
        CONSTRAINT CK_PurchaseRequisition_Status CHECK(Status IN(N'Open',N'Approved',N'Converted',N'Rejected'))
    );
    CREATE INDEX IX_PurchaseRequisition_StatusDate ON dbo.PurchaseRequisition(Status,RequisitionDate DESC,Id DESC) WHERE IsDeleted=0;
END;
GO
