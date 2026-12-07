IF OBJECT_ID(N'dbo.ProductionEntry',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.ProductionEntry
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ProductionEntry PRIMARY KEY,
  ProductionOrderId BIGINT NOT NULL,EntryDate DATE NOT NULL,WorkerId BIGINT NULL,ProducedQuantity DECIMAL(18,3) NOT NULL,
  AcceptedQuantity DECIMAL(18,3) NOT NULL,WastageQuantity DECIMAL(18,3) NOT NULL,LabourCharges DECIMAL(18,2) NOT NULL,
  Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_ProductionEntry_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_ProductionEntry_Order FOREIGN KEY(ProductionOrderId) REFERENCES dbo.ProductionOrder(Id),
  CONSTRAINT FK_ProductionEntry_Worker FOREIGN KEY(WorkerId) REFERENCES dbo.Worker(Id),
  CONSTRAINT CK_ProductionEntry_Quantities CHECK(ProducedQuantity>0 AND AcceptedQuantity>=0 AND WastageQuantity>=0 AND AcceptedQuantity+WastageQuantity<=ProducedQuantity AND LabourCharges>=0)
 );
 CREATE INDEX IX_ProductionEntry_Order ON dbo.ProductionEntry(ProductionOrderId,EntryDate,Id);
END;
GO
