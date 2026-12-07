IF OBJECT_ID(N'dbo.FinishedGoodsMovement',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.FinishedGoodsMovement
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FinishedGoodsMovement PRIMARY KEY,
        ProductId BIGINT NOT NULL,
        MovementDate DATE NOT NULL,
        MovementType NVARCHAR(30) NOT NULL,
        Quantity DECIMAL(18,3) NOT NULL,
        Condition NVARCHAR(10) NOT NULL CONSTRAINT DF_FinishedGoodsMovement_Condition DEFAULT(N'NA'),
        Reference NVARCHAR(120) NULL,
        Barcode NVARCHAR(80) NULL,
        Remarks NVARCHAR(500) NULL,
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_FinishedGoodsMovement_CreatedAt DEFAULT(SYSUTCDATETIME()),
        CONSTRAINT FK_FinishedGoodsMovement_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
        CONSTRAINT CK_FinishedGoodsMovement_Type CHECK(MovementType IN(N'Reserve',N'Release Reservation',N'Outward',N'Sales Return',N'Damaged',N'Adjust +',N'Adjust -',N'Production Inward')),
        CONSTRAINT CK_FinishedGoodsMovement_Condition CHECK(Condition IN(N'NA',N'Good',N'Damaged')),
        CONSTRAINT CK_FinishedGoodsMovement_Quantity CHECK(Quantity>0),
        CONSTRAINT CK_FinishedGoodsMovement_ReturnCondition CHECK(MovementType<>N'Sales Return' OR Condition IN(N'Good',N'Damaged'))
    );
    CREATE INDEX IX_FinishedGoodsMovement_Ledger ON dbo.FinishedGoodsMovement(ProductId,MovementDate,Id) INCLUDE(MovementType,Quantity,Condition);
    CREATE INDEX IX_FinishedGoodsMovement_Reference ON dbo.FinishedGoodsMovement(Reference) WHERE Reference IS NOT NULL;
END;
GO

IF OBJECT_ID(N'dbo.FinishedGoodsMovement',N'U') IS NOT NULL
BEGIN
    IF OBJECT_ID(N'dbo.CK_FinishedGoodsMovement_Type',N'C') IS NOT NULL ALTER TABLE dbo.FinishedGoodsMovement DROP CONSTRAINT CK_FinishedGoodsMovement_Type;
    ALTER TABLE dbo.FinishedGoodsMovement ADD CONSTRAINT CK_FinishedGoodsMovement_Type CHECK(MovementType IN(N'Reserve',N'Release Reservation',N'Outward',N'Sales Return',N'Damaged',N'Adjust +',N'Adjust -',N'Production Inward'));
END;
GO
