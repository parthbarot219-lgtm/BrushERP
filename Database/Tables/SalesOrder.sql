IF OBJECT_ID(N'dbo.SalesOrder',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.SalesOrder
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SalesOrder PRIMARY KEY,
  OrderDate DATE NOT NULL,CustomerId BIGINT NOT NULL,ProductId BIGINT NOT NULL,QuoteId BIGINT NULL,
  Quantity DECIMAL(18,3) NOT NULL,Rate DECIMAL(18,4) NOT NULL,DiscountPercent DECIMAL(7,3) NOT NULL CONSTRAINT DF_SalesOrder_Discount DEFAULT(0),
  DeliveryDate DATE NOT NULL,InvoicedQuantity DECIMAL(18,3) NOT NULL CONSTRAINT DF_SalesOrder_Invoiced DEFAULT(0),
  DispatchedQuantity DECIMAL(18,3) NOT NULL CONSTRAINT DF_SalesOrder_Dispatched DEFAULT(0),
  Status NVARCHAR(24) NOT NULL CONSTRAINT DF_SalesOrder_Status DEFAULT(N'Pending Confirmation'),
  Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_SalesOrder_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_SalesOrder_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT FK_SalesOrder_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT FK_SalesOrder_Quote FOREIGN KEY(QuoteId) REFERENCES dbo.SalesQuotation(Id),
  CONSTRAINT CK_SalesOrder_Values CHECK(Quantity>0 AND Rate>=0 AND DiscountPercent BETWEEN 0 AND 100 AND DeliveryDate>=OrderDate AND InvoicedQuantity>=0 AND DispatchedQuantity>=0 AND InvoicedQuantity<=Quantity AND DispatchedQuantity<=Quantity),
  CONSTRAINT CK_SalesOrder_Status CHECK(Status IN(N'Pending Confirmation',N'Confirmed',N'Cancelled',N'Completed'))
 );
 CREATE UNIQUE INDEX UQ_SalesOrder_Quote ON dbo.SalesOrder(QuoteId) WHERE QuoteId IS NOT NULL;
 CREATE INDEX IX_SalesOrder_Date ON dbo.SalesOrder(OrderDate DESC,Id DESC);
 CREATE INDEX IX_SalesOrder_Customer ON dbo.SalesOrder(CustomerId,Status,Id DESC);
END;
GO
