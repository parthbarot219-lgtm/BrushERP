IF OBJECT_ID(N'dbo.QualityInspection',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.QualityInspection
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_QualityInspection PRIMARY KEY,
  ProductionOrderId BIGINT NOT NULL,InspectionDate DATE NOT NULL,Inspector NVARCHAR(120) NOT NULL,
  InspectedQuantity DECIMAL(18,3) NOT NULL,PassedQuantity DECIMAL(18,3) NOT NULL,ReworkQuantity DECIMAL(18,3) NOT NULL,RejectedQuantity DECIMAL(18,3) NOT NULL,
  Remarks NVARCHAR(500) NULL,MovementId BIGINT NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_QualityInspection_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_QualityInspection_Order FOREIGN KEY(ProductionOrderId) REFERENCES dbo.ProductionOrder(Id),
  CONSTRAINT FK_QualityInspection_Movement FOREIGN KEY(MovementId) REFERENCES dbo.FinishedGoodsMovement(Id),
  CONSTRAINT CK_QualityInspection_Quantities CHECK(InspectedQuantity>0 AND PassedQuantity>=0 AND ReworkQuantity>=0 AND RejectedQuantity>=0 AND PassedQuantity+ReworkQuantity+RejectedQuantity=InspectedQuantity)
 );
 CREATE INDEX IX_QualityInspection_Order ON dbo.QualityInspection(ProductionOrderId,InspectionDate,Id);
END;
GO
