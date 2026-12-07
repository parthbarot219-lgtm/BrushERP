IF OBJECT_ID(N'dbo.ChartOfAccount', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChartOfAccount
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ChartOfAccount PRIMARY KEY,
        Code NVARCHAR(30) NOT NULL,
        Name NVARCHAR(160) NOT NULL,
        AccountGroup NVARCHAR(20) NOT NULL,
        Subgroup NVARCHAR(100) NULL,
        OpeningBalance DECIMAL(18,2) NOT NULL CONSTRAINT DF_ChartOfAccount_OpeningBalance DEFAULT(0),
        IsSystem BIT NOT NULL CONSTRAINT DF_ChartOfAccount_IsSystem DEFAULT(0),
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_ChartOfAccount_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_ChartOfAccount_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_ChartOfAccount_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT UQ_ChartOfAccount_Code UNIQUE(Code),
        CONSTRAINT CK_ChartOfAccount_Group CHECK(AccountGroup IN(N'Assets',N'Liabilities',N'Capital',N'Income',N'Expenses')),
        CONSTRAINT CK_ChartOfAccount_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE INDEX IX_ChartOfAccount_Name ON dbo.ChartOfAccount(Name) INCLUDE(Code,AccountGroup,Status) WHERE IsDeleted=0;
END;
GO
