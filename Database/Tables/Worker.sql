IF OBJECT_ID(N'dbo.Worker', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Worker
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Worker PRIMARY KEY,
        Name NVARCHAR(160) NOT NULL,
        Phone NVARCHAR(25) NULL,
        Address NVARCHAR(300) NULL,
        JoiningDate DATE NULL,
        PayType NVARCHAR(20) NOT NULL,
        MonthlySalary DECIMAL(18,2) NOT NULL CONSTRAINT DF_Worker_MonthlySalary DEFAULT(0),
        PieceRate DECIMAL(18,4) NOT NULL CONSTRAINT DF_Worker_PieceRate DEFAULT(0),
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_Worker_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_Worker_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_Worker_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT CK_Worker_PayType CHECK(PayType IN(N'Fixed Salary',N'Piece Rate')),
        CONSTRAINT CK_Worker_Pay CHECK(MonthlySalary>=0 AND PieceRate>=0),
        CONSTRAINT CK_Worker_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE INDEX IX_Worker_Name ON dbo.Worker(Name) WHERE IsDeleted=0;
END;
GO
