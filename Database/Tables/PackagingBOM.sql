IF OBJECT_ID(N'dbo.PackagingBOM',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.PackagingBOM
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PackagingBOM PRIMARY KEY,
  ConfigurationId BIGINT NOT NULL,MaterialId BIGINT NOT NULL,Level NVARCHAR(12) NOT NULL,
  QuantityPerUnit DECIMAL(18,6) NOT NULL,WastagePercent DECIMAL(7,3) NOT NULL,
  CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PackagingBOM_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_PackagingBOM_Configuration FOREIGN KEY(ConfigurationId) REFERENCES dbo.PackagingConfiguration(Id),
  CONSTRAINT FK_PackagingBOM_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
  CONSTRAINT UQ_PackagingBOM_ConfigMaterialLevel UNIQUE(ConfigurationId,MaterialId,Level),
  CONSTRAINT CK_PackagingBOM_Level CHECK(Level IN(N'Individual',N'Box',N'Carton')),
  CONSTRAINT CK_PackagingBOM_Values CHECK(QuantityPerUnit>0 AND WastagePercent BETWEEN 0 AND 100)
 );
 CREATE INDEX IX_PackagingBOM_Configuration ON dbo.PackagingBOM(ConfigurationId,Level,Id);
END;
GO
