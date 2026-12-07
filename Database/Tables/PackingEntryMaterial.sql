IF OBJECT_ID(N'dbo.PackingEntryMaterial',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.PackingEntryMaterial
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PackingEntryMaterial PRIMARY KEY,
  PackingEntryId BIGINT NOT NULL,MaterialId BIGINT NOT NULL,ConsumedQuantity DECIMAL(18,3) NOT NULL,MovementId BIGINT NOT NULL,
  CONSTRAINT FK_PackingEntryMaterial_Entry FOREIGN KEY(PackingEntryId) REFERENCES dbo.PackingEntry(Id),
  CONSTRAINT FK_PackingEntryMaterial_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
  CONSTRAINT FK_PackingEntryMaterial_Movement FOREIGN KEY(MovementId) REFERENCES dbo.RawMaterialMovement(Id),
  CONSTRAINT UQ_PackingEntryMaterial_Movement UNIQUE(MovementId),
  CONSTRAINT CK_PackingEntryMaterial_Quantity CHECK(ConsumedQuantity>0)
 );
 CREATE INDEX IX_PackingEntryMaterial_Entry ON dbo.PackingEntryMaterial(PackingEntryId,Id);
END;
GO
