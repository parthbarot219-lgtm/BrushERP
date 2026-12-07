IF OBJECT_ID(N'dbo.CompanyBranch', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CompanyBranch
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CompanyBranch PRIMARY KEY,
        ParentId BIGINT NULL,
        Name NVARCHAR(160) NOT NULL,
        Type NVARCHAR(20) NOT NULL,
        City NVARCHAR(80) NULL,
        State NVARCHAR(80) NULL,
        Gstin NVARCHAR(20) NULL,
        Address NVARCHAR(300) NULL,
        Phone NVARCHAR(25) NULL,
        Email NVARCHAR(254) NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_CompanyBranch_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_CompanyBranch_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_CompanyBranch_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT FK_CompanyBranch_Parent FOREIGN KEY(ParentId) REFERENCES dbo.CompanyBranch(Id),
        CONSTRAINT CK_CompanyBranch_Parent CHECK(ParentId IS NULL OR ParentId<>Id),
        CONSTRAINT CK_CompanyBranch_Type CHECK(Type IN(N'Head Office',N'Branch',N'Godown')),
        CONSTRAINT CK_CompanyBranch_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE INDEX IX_CompanyBranch_Name ON dbo.CompanyBranch(Name) WHERE IsDeleted=0;
END;
GO
