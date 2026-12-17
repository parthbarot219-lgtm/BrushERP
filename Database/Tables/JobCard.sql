IF OBJECT_ID(N'dbo.JobCard',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.JobCard
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_JobCard PRIMARY KEY,
  ProductionOrderId BIGINT NOT NULL,WorkerId BIGINT NULL,StartTime DATETIME2(3) NULL,CompletionTime DATETIME2(3) NULL,
  Status NVARCHAR(20) NOT NULL CONSTRAINT DF_JobCard_Status DEFAULT(N'Not Started'),
  CreationType NVARCHAR(20) NOT NULL CONSTRAINT DF_JobCard_CreationType DEFAULT(N'Automatic'),Remarks NVARCHAR(500) NULL,
  CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_JobCard_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_JobCard_Order FOREIGN KEY(ProductionOrderId) REFERENCES dbo.ProductionOrder(Id),
  CONSTRAINT FK_JobCard_Worker FOREIGN KEY(WorkerId) REFERENCES dbo.Worker(Id),
  CONSTRAINT UQ_JobCard_Order UNIQUE(ProductionOrderId),
  CONSTRAINT CK_JobCard_Status CHECK(Status IN(N'Not Started',N'In Progress',N'Completed',N'Cancelled')),
  CONSTRAINT CK_JobCard_CreationType CHECK(CreationType IN(N'Manual',N'Automatic')),
  CONSTRAINT CK_JobCard_Times CHECK(CompletionTime IS NULL OR StartTime IS NOT NULL)
 );
 CREATE INDEX IX_JobCard_Status ON dbo.JobCard(Status,Id DESC);
END;
GO
