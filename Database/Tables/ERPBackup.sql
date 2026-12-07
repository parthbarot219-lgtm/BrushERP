IF OBJECT_ID(N'dbo.ERPBackup', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ERPBackup
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ERPBackup PRIMARY KEY,
        BackupName NVARCHAR(160) NOT NULL,
        BackupType NVARCHAR(20) NOT NULL,
        RecordCount BIGINT NOT NULL CONSTRAINT DF_ERPBackup_RecordCount DEFAULT(0),
        ManifestJson NVARCHAR(MAX) NOT NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_ERPBackup_CreatedAt DEFAULT(SYSUTCDATETIME()),
        CONSTRAINT CK_ERPBackup_Type CHECK(BackupType IN(N'Audit Export',N'Manifest'))
    );
    CREATE INDEX IX_ERPBackup_Created ON dbo.ERPBackup(CreatedAt DESC,Id DESC);
END;
GO
