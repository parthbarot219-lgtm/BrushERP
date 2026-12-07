IF OBJECT_ID(N'dbo.ProductionOrder',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.ProductionOrder
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_ProductionOrder PRIMARY KEY,
  OrderDate DATE NOT NULL,ProductId BIGINT NOT NULL,Size NVARCHAR(50) NULL,Quantity DECIMAL(18,3) NOT NULL,BomVersion NVARCHAR(30) NOT NULL,
  PlannedStart DATE NOT NULL,ExpectedCompletion DATE NOT NULL,WorkerId BIGINT NULL,Status NVARCHAR(30) NOT NULL CONSTRAINT DF_ProductionOrder_Status DEFAULT(N'Draft'),
  Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_ProductionOrder_CreatedAt DEFAULT(SYSUTCDATETIME()),
  UpdatedBy BIGINT NULL,UpdatedAt DATETIME2(3) NULL,IsDeleted BIT NOT NULL CONSTRAINT DF_ProductionOrder_IsDeleted DEFAULT(0),
  CONSTRAINT FK_ProductionOrder_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT FK_ProductionOrder_Worker FOREIGN KEY(WorkerId) REFERENCES dbo.Worker(Id),
  CONSTRAINT CK_ProductionOrder_Quantity CHECK(Quantity>0),
  CONSTRAINT CK_ProductionOrder_Dates CHECK(PlannedStart>=OrderDate AND ExpectedCompletion>=PlannedStart),
  CONSTRAINT CK_ProductionOrder_Status CHECK(Status IN(N'Draft',N'Approved',N'Material Pending',N'Ready for Production',N'In Progress',N'Quality Checking',N'Completed',N'Cancelled'))
 );
 CREATE INDEX IX_ProductionOrder_StatusDate ON dbo.ProductionOrder(Status,OrderDate DESC,Id DESC) WHERE IsDeleted=0;
END;
GO
