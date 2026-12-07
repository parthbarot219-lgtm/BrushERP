IF OBJECT_ID(N'dbo.ReworkEntry',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.ReworkEntry
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ReworkEntry PRIMARY KEY,
  QualityInspectionId BIGINT NOT NULL,EntryDate DATE NOT NULL,ReworkedOkQuantity DECIMAL(18,3) NOT NULL,FailedQuantity DECIMAL(18,3) NOT NULL,
  Remarks NVARCHAR(500) NULL,MovementId BIGINT NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_ReworkEntry_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_ReworkEntry_Inspection FOREIGN KEY(QualityInspectionId) REFERENCES dbo.QualityInspection(Id),
  CONSTRAINT FK_ReworkEntry_Movement FOREIGN KEY(MovementId) REFERENCES dbo.FinishedGoodsMovement(Id),
  CONSTRAINT CK_ReworkEntry_Quantities CHECK(ReworkedOkQuantity>=0 AND FailedQuantity>=0 AND ReworkedOkQuantity+FailedQuantity>0)
 );
 CREATE INDEX IX_ReworkEntry_Inspection ON dbo.ReworkEntry(QualityInspectionId,EntryDate,Id);
END;
GO
