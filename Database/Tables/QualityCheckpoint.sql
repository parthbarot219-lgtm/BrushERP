IF OBJECT_ID(N'dbo.QualityCheckpoint',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.QualityCheckpoint
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_QualityCheckpoint PRIMARY KEY,
  QualityInspectionId BIGINT NOT NULL,CheckpointName NVARCHAR(80) NOT NULL,Result NVARCHAR(20) NOT NULL,
  DefectQuantity DECIMAL(18,3) NOT NULL CONSTRAINT DF_QualityCheckpoint_Defect DEFAULT(0),Remarks NVARCHAR(500) NULL,
  CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_QualityCheckpoint_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_QualityCheckpoint_Inspection FOREIGN KEY(QualityInspectionId) REFERENCES dbo.QualityInspection(Id),
  CONSTRAINT UQ_QualityCheckpoint_Inspection_Name UNIQUE(QualityInspectionId,CheckpointName),
  CONSTRAINT CK_QualityCheckpoint_Name CHECK(CheckpointName IN(N'Brush bristle quality',N'Bristle fixing',N'Handle quality',N'Ferrule fitting',N'Glue quality',N'Finishing',N'Size verification',N'Packaging quality',N'Roller fabric quality',N'Roller frame quality')),
  CONSTRAINT CK_QualityCheckpoint_Result CHECK(Result IN(N'Passed',N'Failed',N'Rework Required')),
  CONSTRAINT CK_QualityCheckpoint_Defect CHECK(DefectQuantity>=0 AND ((Result=N'Passed' AND DefectQuantity=0) OR (Result<>N'Passed' AND DefectQuantity>0)))
 );
 CREATE INDEX IX_QualityCheckpoint_Inspection ON dbo.QualityCheckpoint(QualityInspectionId,Id);
END;
GO
