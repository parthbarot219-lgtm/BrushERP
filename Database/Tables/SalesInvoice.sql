IF OBJECT_ID(N'dbo.SalesInvoice',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.SalesInvoice
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SalesInvoice PRIMARY KEY,
  InvoiceDate DATE NOT NULL,InvoiceNumber AS (N'INV-'+CONVERT(NVARCHAR(4),DATEPART(YEAR,InvoiceDate))+N'-'+RIGHT(N'00000000'+CONVERT(NVARCHAR(20),Id),8)) PERSISTED,
  SalesOrderId BIGINT NOT NULL,BranchId BIGINT NOT NULL,CustomerId BIGINT NOT NULL,ProductId BIGINT NOT NULL,
  Quantity DECIMAL(18,3) NOT NULL,Rate DECIMAL(18,4) NOT NULL,DiscountPercent DECIMAL(7,3) NOT NULL,GstPercent DECIMAL(5,2) NOT NULL,Hsn NVARCHAR(20) NULL,
  Subtotal DECIMAL(18,2) NOT NULL,DiscountAmount DECIMAL(18,2) NOT NULL,TaxableValue DECIMAL(18,2) NOT NULL,
  CgstAmount DECIMAL(18,2) NOT NULL,SgstAmount DECIMAL(18,2) NOT NULL,IgstAmount DECIMAL(18,2) NOT NULL,TotalTax DECIMAL(18,2) NOT NULL,InvoiceTotal DECIMAL(18,2) NOT NULL,
  SellerState NVARCHAR(80) NOT NULL,CustomerState NVARCHAR(80) NOT NULL,GstType NVARCHAR(16) NOT NULL,
  PaidAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_SalesInvoice_Paid DEFAULT(0),CreditNoteAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_SalesInvoice_CreditNotes DEFAULT(0),BalanceAmount DECIMAL(18,2) NOT NULL,CustomerCreditAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_SalesInvoice_CustomerCredit DEFAULT(0),
  PaymentStatus NVARCHAR(12) NOT NULL CONSTRAINT DF_SalesInvoice_PaymentStatus DEFAULT(N'Unpaid'),
  BillingAddress NVARCHAR(300) NULL,ShippingAddress NVARCHAR(300) NULL,ReceivableAccountId BIGINT NOT NULL,SalesAccountId BIGINT NOT NULL,TaxAccountId BIGINT NOT NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_SalesInvoice_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_SalesInvoice_Order FOREIGN KEY(SalesOrderId) REFERENCES dbo.SalesOrder(Id),
  CONSTRAINT FK_SalesInvoice_Branch FOREIGN KEY(BranchId) REFERENCES dbo.CompanyBranch(Id),
  CONSTRAINT FK_SalesInvoice_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT FK_SalesInvoice_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT FK_SalesInvoice_ReceivableAccount FOREIGN KEY(ReceivableAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_SalesInvoice_SalesAccount FOREIGN KEY(SalesAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_SalesInvoice_TaxAccount FOREIGN KEY(TaxAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT UQ_SalesInvoice_Number UNIQUE(InvoiceNumber),
  CONSTRAINT CK_SalesInvoice_GstType CHECK(GstType IN(N'Intra-State',N'Inter-State')),
  CONSTRAINT CK_SalesInvoice_Totals CHECK(Quantity>0 AND Rate>=0 AND DiscountPercent BETWEEN 0 AND 100 AND GstPercent BETWEEN 0 AND 100 AND Subtotal>=0 AND DiscountAmount>=0 AND TaxableValue>=0 AND CgstAmount>=0 AND SgstAmount>=0 AND IgstAmount>=0 AND TotalTax=CgstAmount+SgstAmount+IgstAmount AND InvoiceTotal=TaxableValue+TotalTax AND PaidAmount>=0 AND PaidAmount<=InvoiceTotal AND CreditNoteAmount>=0 AND CreditNoteAmount<=InvoiceTotal AND BalanceAmount=CASE WHEN InvoiceTotal-PaidAmount-CreditNoteAmount>0 THEN InvoiceTotal-PaidAmount-CreditNoteAmount ELSE 0 END AND CustomerCreditAmount=CASE WHEN PaidAmount>InvoiceTotal-CreditNoteAmount THEN PaidAmount-(InvoiceTotal-CreditNoteAmount) ELSE 0 END),
  CONSTRAINT CK_SalesInvoice_PaymentStatus CHECK(PaymentStatus IN(N'Unpaid',N'Partial',N'Paid',N'Credited'))
 );
 CREATE INDEX IX_SalesInvoice_Date ON dbo.SalesInvoice(InvoiceDate DESC,Id DESC);
 CREATE INDEX IX_SalesInvoice_Customer ON dbo.SalesInvoice(CustomerId,PaymentStatus,Id DESC);
 CREATE INDEX IX_SalesInvoice_Order ON dbo.SalesInvoice(SalesOrderId,Id);
END;
GO
IF COL_LENGTH(N'dbo.SalesInvoice',N'ReceivableAccountId') IS NULL ALTER TABLE dbo.SalesInvoice ADD ReceivableAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.SalesInvoice',N'SalesAccountId') IS NULL ALTER TABLE dbo.SalesInvoice ADD SalesAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.SalesInvoice',N'TaxAccountId') IS NULL ALTER TABLE dbo.SalesInvoice ADD TaxAccountId BIGINT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesInvoice') AND name=N'FK_SalesInvoice_ReceivableAccount') ALTER TABLE dbo.SalesInvoice ADD CONSTRAINT FK_SalesInvoice_ReceivableAccount FOREIGN KEY(ReceivableAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesInvoice') AND name=N'FK_SalesInvoice_SalesAccount') ALTER TABLE dbo.SalesInvoice ADD CONSTRAINT FK_SalesInvoice_SalesAccount FOREIGN KEY(SalesAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesInvoice') AND name=N'FK_SalesInvoice_TaxAccount') ALTER TABLE dbo.SalesInvoice ADD CONSTRAINT FK_SalesInvoice_TaxAccount FOREIGN KEY(TaxAccountId) REFERENCES dbo.ChartOfAccount(Id);
GO
IF COL_LENGTH(N'dbo.SalesInvoice',N'CreditNoteAmount') IS NULL
 ALTER TABLE dbo.SalesInvoice ADD CreditNoteAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_SalesInvoice_CreditNotes DEFAULT(0) WITH VALUES;
IF COL_LENGTH(N'dbo.SalesInvoice',N'CustomerCreditAmount') IS NULL
 ALTER TABLE dbo.SalesInvoice ADD CustomerCreditAmount DECIMAL(18,2) NOT NULL CONSTRAINT DF_SalesInvoice_CustomerCredit DEFAULT(0) WITH VALUES;
IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.SalesInvoice') AND name=N'CK_SalesInvoice_Totals') ALTER TABLE dbo.SalesInvoice DROP CONSTRAINT CK_SalesInvoice_Totals;
ALTER TABLE dbo.SalesInvoice ADD CONSTRAINT CK_SalesInvoice_Totals CHECK(Quantity>0 AND Rate>=0 AND DiscountPercent BETWEEN 0 AND 100 AND GstPercent BETWEEN 0 AND 100 AND Subtotal>=0 AND DiscountAmount>=0 AND TaxableValue>=0 AND CgstAmount>=0 AND SgstAmount>=0 AND IgstAmount>=0 AND TotalTax=CgstAmount+SgstAmount+IgstAmount AND InvoiceTotal=TaxableValue+TotalTax AND PaidAmount>=0 AND PaidAmount<=InvoiceTotal AND CreditNoteAmount>=0 AND CreditNoteAmount<=InvoiceTotal AND BalanceAmount=CASE WHEN InvoiceTotal-PaidAmount-CreditNoteAmount>0 THEN InvoiceTotal-PaidAmount-CreditNoteAmount ELSE 0 END AND CustomerCreditAmount=CASE WHEN PaidAmount>InvoiceTotal-CreditNoteAmount THEN PaidAmount-(InvoiceTotal-CreditNoteAmount) ELSE 0 END);
IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.SalesInvoice') AND name=N'CK_SalesInvoice_PaymentStatus') ALTER TABLE dbo.SalesInvoice DROP CONSTRAINT CK_SalesInvoice_PaymentStatus;
ALTER TABLE dbo.SalesInvoice ADD CONSTRAINT CK_SalesInvoice_PaymentStatus CHECK(PaymentStatus IN(N'Unpaid',N'Partial',N'Paid',N'Credited'));
GO
