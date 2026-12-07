IF OBJECT_ID(N'dbo.Supplier', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Supplier
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Supplier PRIMARY KEY,
        Name NVARCHAR(160) NOT NULL,
        ContactPerson NVARCHAR(120) NULL,
        Phone NVARCHAR(25) NULL,
        Email NVARCHAR(254) NULL,
        Gstin NVARCHAR(20) NULL,
        Address NVARCHAR(300) NULL,
        City NVARCHAR(80) NULL,
        State NVARCHAR(80) NULL,
        PaymentTerms NVARCHAR(20) NOT NULL,
        OpeningBalance DECIMAL(18,2) NOT NULL CONSTRAINT DF_Supplier_OpeningBalance DEFAULT(0),
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_Supplier_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_Supplier_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_Supplier_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT CK_Supplier_PaymentTerms CHECK(PaymentTerms IN(N'Advance',N'7 days',N'15 days',N'30 days')),
        CONSTRAINT CK_Supplier_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE INDEX IX_Supplier_Name ON dbo.Supplier(Name) WHERE IsDeleted=0;
END;
GO
