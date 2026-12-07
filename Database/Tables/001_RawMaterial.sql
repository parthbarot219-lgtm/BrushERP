IF OBJECT_ID(N'dbo.RawMaterial', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.RawMaterial
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RawMaterial PRIMARY KEY,
        Code NVARCHAR(50) NOT NULL,
        Name NVARCHAR(160) NOT NULL,
        Category NVARCHAR(40) NOT NULL,
        Unit NVARCHAR(20) NOT NULL,
        PurchaseRate DECIMAL(18,4) NOT NULL CONSTRAINT DF_RawMaterial_PurchaseRate DEFAULT (0),
        GstPercent DECIMAL(5,2) NOT NULL CONSTRAINT DF_RawMaterial_GstPercent DEFAULT (0),
        Hsn NVARCHAR(20) NULL,
        MinimumStock DECIMAL(18,3) NOT NULL CONSTRAINT DF_RawMaterial_MinimumStock DEFAULT (0),
        OpeningStock DECIMAL(18,3) NOT NULL CONSTRAINT DF_RawMaterial_OpeningStock DEFAULT (0),
        PreferredSupplier NVARCHAR(160) NULL,
        StorageLocation NVARCHAR(120) NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_RawMaterial_Status DEFAULT (N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_RawMaterial_IsDeleted DEFAULT (0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_RawMaterial_CreatedAt DEFAULT (SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT UQ_RawMaterial_Code UNIQUE (Code),
        CONSTRAINT CK_RawMaterial_Category CHECK (Category IN (N'Bristles',N'Handles',N'Ferrule',N'Adhesive',N'Roller Parts',N'Packaging',N'Other')),
        CONSTRAINT CK_RawMaterial_Unit CHECK (Unit IN (N'Kg',N'Gm',N'Pcs',N'Ltr',N'Mtr',N'Box')),
        CONSTRAINT CK_RawMaterial_Rates CHECK (PurchaseRate >= 0 AND GstPercent BETWEEN 0 AND 100 AND MinimumStock >= 0 AND OpeningStock >= 0),
        CONSTRAINT CK_RawMaterial_Status CHECK (Status IN (N'Active',N'Inactive'))
    );

    CREATE INDEX IX_RawMaterial_Name ON dbo.RawMaterial(Name) INCLUDE (Code, Category, Unit, Status) WHERE IsDeleted = 0;
    CREATE INDEX IX_RawMaterial_Status ON dbo.RawMaterial(Status, Category) WHERE IsDeleted = 0;
END;
GO

IF OBJECT_ID(N'dbo.AuditLog', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AuditLog
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_AuditLog PRIMARY KEY,
        UserId BIGINT NULL,
        Module NVARCHAR(80) NOT NULL,
        RecordReference NVARCHAR(120) NOT NULL,
        Action NVARCHAR(30) NOT NULL,
        Details NVARCHAR(MAX) NULL,
        OccurredAt DATETIME2(3) NOT NULL CONSTRAINT DF_AuditLog_OccurredAt DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT CK_AuditLog_Details CHECK (Details IS NULL OR ISJSON(Details) = 1)
    );
    CREATE INDEX IX_AuditLog_Module_Record ON dbo.AuditLog(Module, RecordReference, OccurredAt DESC);
END;
GO
