IF OBJECT_ID(N'dbo.DeliveryChallan',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.DeliveryChallan
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DeliveryChallan PRIMARY KEY,
  ChallanDate DATE NOT NULL,ChallanNumber AS (N'DC-'+CONVERT(NVARCHAR(4),DATEPART(YEAR,ChallanDate))+N'-'+RIGHT(N'00000000'+CONVERT(NVARCHAR(20),Id),8)) PERSISTED,
  SalesOrderId BIGINT NOT NULL,SalesInvoiceId BIGINT NOT NULL,CustomerId BIGINT NOT NULL,ProductId BIGINT NOT NULL,
  Quantity DECIMAL(18,3) NOT NULL,TransportName NVARCHAR(120) NULL,LRNumber NVARCHAR(80) NULL,VehicleNumber NVARCHAR(30) NULL,
  ParcelCount INT NOT NULL,WeightKg DECIMAL(18,3) NOT NULL CONSTRAINT DF_DeliveryChallan_Weight DEFAULT(0),FreightAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_DeliveryChallan_Freight DEFAULT(0),
  ReservationMovementId BIGINT NOT NULL,OutwardMovementId BIGINT NOT NULL,Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_DeliveryChallan_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_DeliveryChallan_Order FOREIGN KEY(SalesOrderId) REFERENCES dbo.SalesOrder(Id),
  CONSTRAINT FK_DeliveryChallan_Invoice FOREIGN KEY(SalesInvoiceId) REFERENCES dbo.SalesInvoice(Id),
  CONSTRAINT FK_DeliveryChallan_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT FK_DeliveryChallan_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT FK_DeliveryChallan_ReservationMovement FOREIGN KEY(ReservationMovementId) REFERENCES dbo.FinishedGoodsMovement(Id),
  CONSTRAINT FK_DeliveryChallan_OutwardMovement FOREIGN KEY(OutwardMovementId) REFERENCES dbo.FinishedGoodsMovement(Id),
  CONSTRAINT UQ_DeliveryChallan_Number UNIQUE(ChallanNumber),
  CONSTRAINT UQ_DeliveryChallan_ReservationMovement UNIQUE(ReservationMovementId),
  CONSTRAINT UQ_DeliveryChallan_OutwardMovement UNIQUE(OutwardMovementId),
  CONSTRAINT CK_DeliveryChallan_Values CHECK(Quantity>0 AND ParcelCount>0 AND WeightKg>=0 AND FreightAmount>=0)
 );
 CREATE INDEX IX_DeliveryChallan_Date ON dbo.DeliveryChallan(ChallanDate DESC,Id DESC);
 CREATE INDEX IX_DeliveryChallan_Order ON dbo.DeliveryChallan(SalesOrderId,SalesInvoiceId,Id);
END;
GO
