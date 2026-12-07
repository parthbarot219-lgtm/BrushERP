IF OBJECT_ID(N'dbo.MaterialIssue',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.MaterialIssue
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_MaterialIssue PRIMARY KEY,
  ProductionOrderId BIGINT NOT NULL,MaterialId BIGINT NOT NULL,IssueDate DATE NOT NULL,RequiredQuantity DECIMAL(18,3) NOT NULL,IssuedQuantity DECIMAL(18,3) NOT NULL,
  ReturnedQuantity DECIMAL(18,3) NOT NULL CONSTRAINT DF_MaterialIssue_Returned DEFAULT(0),WastageQuantity DECIMAL(18,3) NOT NULL CONSTRAINT DF_MaterialIssue_Wastage DEFAULT(0),MovementId BIGINT NOT NULL,
  CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_MaterialIssue_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_MaterialIssue_Order FOREIGN KEY(ProductionOrderId) REFERENCES dbo.ProductionOrder(Id),
  CONSTRAINT FK_MaterialIssue_Material FOREIGN KEY(MaterialId) REFERENCES dbo.RawMaterial(Id),
  CONSTRAINT FK_MaterialIssue_Movement FOREIGN KEY(MovementId) REFERENCES dbo.RawMaterialMovement(Id),
  CONSTRAINT UQ_MaterialIssue_OrderMaterial UNIQUE(ProductionOrderId,MaterialId),
  CONSTRAINT CK_MaterialIssue_Quantity CHECK(RequiredQuantity>0 AND IssuedQuantity>0 AND ReturnedQuantity>=0 AND WastageQuantity>=0 AND ReturnedQuantity+WastageQuantity<=IssuedQuantity)
 );
 CREATE INDEX IX_MaterialIssue_Order ON dbo.MaterialIssue(ProductionOrderId,MaterialId);
END;
GO
