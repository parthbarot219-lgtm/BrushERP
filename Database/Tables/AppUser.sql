IF OBJECT_ID(N'dbo.AppUser', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.AppUser
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_AppUser PRIMARY KEY,
        Username NVARCHAR(120) NOT NULL,
        FullName NVARCHAR(160) NOT NULL,
        PasswordHash VARBINARY(32) NOT NULL,
        Phone NVARCHAR(25) NULL,
        Role NVARCHAR(30) NOT NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_AppUser_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_AppUser_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_AppUser_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT UQ_AppUser_Username UNIQUE(Username),
        CONSTRAINT CK_AppUser_Role CHECK(Role IN(N'Owner',N'Accountant',N'Store Manager',N'Production Supervisor',N'Worker')),
        CONSTRAINT CK_AppUser_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE INDEX IX_AppUser_Role ON dbo.AppUser(Role,Status) WHERE IsDeleted=0;
END;
GO
