IF OBJECT_ID(N'dbo.PhysicalVerification',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PhysicalVerification
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PhysicalVerification PRIMARY KEY,
        VerificationDate DATE NOT NULL,
        MaterialId BIGINT NOT NULL,
        CountedQuantity DECIMAL(18,3) NOT NULL,
        BookQuantity DECIMAL(18,3) NULL,
        Difference DECIMAL(18,3) NULL,
        Remarks NVARCHAR(500) NULL,
        IsPosted BIT NOT NULL CONSTRAINT DF_PhysicalVerification_IsPosted DEFAULT(0),
        PostMovementId BIGINT NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PhysicalVerification_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        IsDeleted BIT NOT NULL CONSTRAINT DF_PhysicalVerification_IsDeleted DEFAULT(0),
        CONSTRAINT FK_PhysicalVerification_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
        CONSTRAINT FK_PhysicalVerification_PostMovement FOREIGN KEY(PostMovementId) REFERENCES dbo.RawMaterialMovement(Id),
        CONSTRAINT CK_PhysicalVerification_Count CHECK(CountedQuantity>=0),
        CONSTRAINT CK_PhysicalVerification_Posted CHECK((IsPosted=0 AND BookQuantity IS NULL AND Difference IS NULL AND PostMovementId IS NULL) OR (IsPosted=1 AND BookQuantity IS NOT NULL AND Difference IS NOT NULL))
    );
    CREATE INDEX IX_PhysicalVerification_Date ON dbo.PhysicalVerification(VerificationDate DESC,Id DESC) WHERE IsDeleted=0;
    CREATE INDEX IX_PhysicalVerification_Material ON dbo.PhysicalVerification(MaterialId,VerificationDate DESC) WHERE IsDeleted=0;
END;
GO
