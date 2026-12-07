IF OBJECT_ID(N'dbo.PackagingConfiguration',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.PackagingConfiguration
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PackagingConfiguration PRIMARY KEY,
  ProductId BIGINT NOT NULL,ConfigurationName NVARCHAR(100) NOT NULL,CustomerId BIGINT NULL,
  IndividualPackType NVARCHAR(20) NOT NULL,PiecesPerBox DECIMAL(18,3) NOT NULL,BoxesPerCarton DECIMAL(18,3) NOT NULL,
  Status NVARCHAR(12) NOT NULL CONSTRAINT DF_PackagingConfiguration_Status DEFAULT(N'Active'),
  CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PackagingConfiguration_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_PackagingConfiguration_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT FK_PackagingConfiguration_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT UQ_PackagingConfiguration_Name UNIQUE(ProductId,ConfigurationName,CustomerId),
  CONSTRAINT CK_PackagingConfiguration_PackType CHECK(IndividualPackType IN(N'Poly bag',N'Blister pack',N'Shrink wrap',N'None')),
  CONSTRAINT CK_PackagingConfiguration_Quantities CHECK(PiecesPerBox>0 AND ROUND(PiecesPerBox,0)=PiecesPerBox AND BoxesPerCarton>0 AND ROUND(BoxesPerCarton,0)=BoxesPerCarton),
  CONSTRAINT CK_PackagingConfiguration_Status CHECK(Status IN(N'Active',N'Inactive'))
 );
 CREATE INDEX IX_PackagingConfiguration_Product ON dbo.PackagingConfiguration(ProductId,Status,Id DESC);
END;
GO
