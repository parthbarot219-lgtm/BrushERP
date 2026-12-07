IF OBJECT_ID(N'dbo.FinishedProduct', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.FinishedProduct
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FinishedProduct PRIMARY KEY,
        Code NVARCHAR(50) NOT NULL,
        Name NVARCHAR(160) NOT NULL,
        Category NVARCHAR(50) NOT NULL,
        Brand NVARCHAR(100) NULL,
        Size NVARCHAR(50) NULL,
        Variant NVARCHAR(100) NULL,
        Unit NVARCHAR(20) NOT NULL,
        Barcode NVARCHAR(80) NULL,
        Hsn NVARCHAR(20) NULL,
        GstPercent DECIMAL(5,2) NOT NULL CONSTRAINT DF_FinishedProduct_Gst DEFAULT(0),
        StandardPrice DECIMAL(18,2) NOT NULL CONSTRAINT DF_FinishedProduct_StandardPrice DEFAULT(0),
        DealerPrice DECIMAL(18,2) NOT NULL CONSTRAINT DF_FinishedProduct_DealerPrice DEFAULT(0),
        DistributorPrice DECIMAL(18,2) NOT NULL CONSTRAINT DF_FinishedProduct_DistributorPrice DEFAULT(0),
        RetailPrice DECIMAL(18,2) NOT NULL CONSTRAINT DF_FinishedProduct_RetailPrice DEFAULT(0),
        MinimumStock DECIMAL(18,3) NOT NULL CONSTRAINT DF_FinishedProduct_MinimumStock DEFAULT(0),
        OpeningStock DECIMAL(18,3) NOT NULL CONSTRAINT DF_FinishedProduct_OpeningStock DEFAULT(0),
        PackConfiguration NVARCHAR(120) NULL,
        ImageUrl NVARCHAR(500) NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_FinishedProduct_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_FinishedProduct_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_FinishedProduct_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT UQ_FinishedProduct_Code UNIQUE(Code),
        CONSTRAINT CK_FinishedProduct_Category CHECK(Category IN(N'Paint Brushes',N'Paint Rollers',N'Roller Refills',N'Other Manufacturing Products')),
        CONSTRAINT CK_FinishedProduct_Unit CHECK(Unit IN(N'Pcs',N'Dozen',N'Box',N'Carton',N'Set')),
        CONSTRAINT CK_FinishedProduct_Amounts CHECK(GstPercent BETWEEN 0 AND 100 AND StandardPrice>=0 AND DealerPrice>=0 AND DistributorPrice>=0 AND RetailPrice>=0 AND MinimumStock>=0 AND OpeningStock>=0),
        CONSTRAINT CK_FinishedProduct_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE UNIQUE INDEX UQ_FinishedProduct_Barcode ON dbo.FinishedProduct(Barcode) WHERE Barcode IS NOT NULL;
    CREATE INDEX IX_FinishedProduct_Name ON dbo.FinishedProduct(Name) INCLUDE(Code,Category,Unit,Status) WHERE IsDeleted=0;
END;
GO
