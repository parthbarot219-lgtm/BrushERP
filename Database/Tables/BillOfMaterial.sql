IF OBJECT_ID(N'dbo.BillOfMaterial',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.BillOfMaterial
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_BillOfMaterial PRIMARY KEY,
  ProductId BIGINT NOT NULL,Version NVARCHAR(30) NOT NULL,MaterialId BIGINT NOT NULL,QuantityPerPiece DECIMAL(18,6) NOT NULL,WastagePercent DECIMAL(7,3) NOT NULL,
  LabourPerPiece DECIMAL(18,4) NOT NULL,EffectiveDate DATE NOT NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_BillOfMaterial_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_BillOfMaterial_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT FK_BillOfMaterial_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
  CONSTRAINT UQ_BillOfMaterial_ProductVersionMaterial UNIQUE(ProductId,Version,MaterialId),
  CONSTRAINT CK_BillOfMaterial_Values CHECK(QuantityPerPiece>0 AND WastagePercent BETWEEN 0 AND 100 AND LabourPerPiece>=0)
 );
 CREATE INDEX IX_BillOfMaterial_ProductVersion ON dbo.BillOfMaterial(ProductId,Version,EffectiveDate);
END;
GO
