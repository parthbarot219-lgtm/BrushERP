IF OBJECT_ID(N'dbo.MaterialIssueAdjustment',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.MaterialIssueAdjustment
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_MaterialIssueAdjustment PRIMARY KEY,
  MaterialIssueId BIGINT NOT NULL,AdjustmentDate DATE NOT NULL,ReturnedQuantity DECIMAL(18,3) NOT NULL,WastageQuantity DECIMAL(18,3) NOT NULL,
  MovementId BIGINT NULL,Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_MaterialIssueAdjustment_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_MaterialIssueAdjustment_Issue FOREIGN KEY(MaterialIssueId) REFERENCES dbo.MaterialIssue(Id),
  CONSTRAINT FK_MaterialIssueAdjustment_Movement FOREIGN KEY(MovementId) REFERENCES dbo.RawMaterialMovement(Id),
  CONSTRAINT CK_MaterialIssueAdjustment_Quantities CHECK(ReturnedQuantity>=0 AND WastageQuantity>=0 AND ReturnedQuantity+WastageQuantity>0)
 );
 CREATE INDEX IX_MaterialIssueAdjustment_Issue ON dbo.MaterialIssueAdjustment(MaterialIssueId,AdjustmentDate,Id);
END;
GO
