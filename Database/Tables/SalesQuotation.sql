IF OBJECT_ID(N'dbo.SalesQuotation',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.SalesQuotation
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SalesQuotation PRIMARY KEY,
  QuotationDate DATE NOT NULL,CustomerId BIGINT NOT NULL,ProductId BIGINT NOT NULL,Quantity DECIMAL(18,3) NOT NULL,
  Rate DECIMAL(18,4) NOT NULL,DiscountPercent DECIMAL(7,3) NOT NULL CONSTRAINT DF_SalesQuotation_Discount DEFAULT(0),
  ValidUntil DATE NOT NULL,Status NVARCHAR(12) NOT NULL CONSTRAINT DF_SalesQuotation_Status DEFAULT(N'Open'),
  Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_SalesQuotation_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_SalesQuotation_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT FK_SalesQuotation_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT CK_SalesQuotation_Values CHECK(Quantity>0 AND Rate>=0 AND DiscountPercent BETWEEN 0 AND 100 AND ValidUntil>=QuotationDate),
  CONSTRAINT CK_SalesQuotation_Status CHECK(Status IN(N'Open',N'Accepted',N'Rejected',N'Expired',N'Converted'))
 );
 CREATE INDEX IX_SalesQuotation_Date ON dbo.SalesQuotation(QuotationDate DESC,Id DESC);
 CREATE INDEX IX_SalesQuotation_Customer ON dbo.SalesQuotation(CustomerId,Status,Id DESC);
END;
GO
