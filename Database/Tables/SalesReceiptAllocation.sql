IF OBJECT_ID(N'dbo.SalesReceiptAllocation',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.SalesReceiptAllocation
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SalesReceiptAllocation PRIMARY KEY,
  SalesReceiptId BIGINT NOT NULL,SalesInvoiceId BIGINT NOT NULL,Amount DECIMAL(18,2) NOT NULL,
  CONSTRAINT FK_SalesReceiptAllocation_Receipt FOREIGN KEY(SalesReceiptId) REFERENCES dbo.SalesReceipt(Id),
  CONSTRAINT FK_SalesReceiptAllocation_Invoice FOREIGN KEY(SalesInvoiceId) REFERENCES dbo.SalesInvoice(Id),
  CONSTRAINT UQ_SalesReceiptAllocation_ReceiptInvoice UNIQUE(SalesReceiptId,SalesInvoiceId),
  CONSTRAINT CK_SalesReceiptAllocation_Amount CHECK(Amount>0)
 );
 CREATE INDEX IX_SalesReceiptAllocation_Invoice ON dbo.SalesReceiptAllocation(SalesInvoiceId,Id);
END;
GO
