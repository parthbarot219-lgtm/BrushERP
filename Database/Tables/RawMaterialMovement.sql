IF OBJECT_ID(N'dbo.RawMaterialMovement',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.RawMaterialMovement
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RawMaterialMovement PRIMARY KEY,
        MaterialId BIGINT NOT NULL,
        MovementDate DATE NOT NULL,
        MovementType NVARCHAR(30) NOT NULL,
        Quantity DECIMAL(18,3) NOT NULL,
        Rate DECIMAL(18,4) NOT NULL CONSTRAINT DF_RawMaterialMovement_Rate DEFAULT(0),
        Reference NVARCHAR(120) NULL,
        FromLocation NVARCHAR(120) NULL,
        ToLocation NVARCHAR(120) NULL,
        Remarks NVARCHAR(500) NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_RawMaterialMovement_CreatedAt DEFAULT(SYSUTCDATETIME()),
        CONSTRAINT FK_RawMaterialMovement_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
        CONSTRAINT CK_RawMaterialMovement_Type CHECK(MovementType IN(N'Opening',N'Purchase Inward',N'Return from Production',N'Adjust +',N'Issue to Production',N'Packaging Consumption',N'Adjust -',N'Damaged',N'Return to Supplier',N'Transfer')),
        CONSTRAINT CK_RawMaterialMovement_Quantity CHECK(Quantity>0 AND Rate>=0),
        CONSTRAINT CK_RawMaterialMovement_Transfer CHECK((MovementType=N'Transfer' AND NULLIF(LTRIM(RTRIM(FromLocation)),N'') IS NOT NULL AND NULLIF(LTRIM(RTRIM(ToLocation)),N'') IS NOT NULL AND FromLocation<>ToLocation) OR MovementType<>N'Transfer')
    );
    CREATE INDEX IX_RawMaterialMovement_Ledger ON dbo.RawMaterialMovement(MaterialId,MovementDate,Id) INCLUDE(MovementType,Quantity,Rate,FromLocation,ToLocation);
    CREATE INDEX IX_RawMaterialMovement_Reference ON dbo.RawMaterialMovement(Reference) WHERE Reference IS NOT NULL;
END;
GO
IF OBJECT_ID(N'dbo.RawMaterialMovement',N'U') IS NOT NULL AND NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.RawMaterialMovement') AND name=N'CK_RawMaterialMovement_Type' AND definition LIKE N'%Packaging Consumption%')
BEGIN
 ALTER TABLE dbo.RawMaterialMovement DROP CONSTRAINT CK_RawMaterialMovement_Type;
 ALTER TABLE dbo.RawMaterialMovement ADD CONSTRAINT CK_RawMaterialMovement_Type CHECK(MovementType IN(N'Opening',N'Purchase Inward',N'Return from Production',N'Adjust +',N'Issue to Production',N'Packaging Consumption',N'Adjust -',N'Damaged',N'Return to Supplier',N'Transfer'));
END;
GO
