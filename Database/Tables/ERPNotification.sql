IF OBJECT_ID(N'dbo.ERPNotification', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ERPNotification
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ERPNotification PRIMARY KEY,
        Category NVARCHAR(40) NOT NULL,
        Title NVARCHAR(160) NOT NULL,
        Message NVARCHAR(500) NOT NULL,
        Severity NVARCHAR(12) NOT NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_ERPNotification_Status DEFAULT(N'Open'),
        ReferenceModule NVARCHAR(40) NULL,
        ReferenceId BIGINT NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_ERPNotification_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT CK_ERPNotification_Severity CHECK(Severity IN(N'High',N'Medium',N'Low')),
        CONSTRAINT CK_ERPNotification_Status CHECK(Status IN(N'Open',N'Done'))
    );
    CREATE INDEX IX_ERPNotification_Status ON dbo.ERPNotification(Status,Severity,CreatedAt DESC);
END;
GO
