IF OBJECT_ID(N'dbo.PurchaseInvoice',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.PurchaseInvoice
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PurchaseInvoice PRIMARY KEY,
  PurchaseOrderId BIGINT NOT NULL, InvoiceNumber NVARCHAR(80) NOT NULL, InvoiceDate DATE NOT NULL, BilledQuantity DECIMAL(18,3) NOT NULL,
  Rate DECIMAL(18,4) NOT NULL, GstPercent DECIMAL(5,2) NOT NULL, TaxableAmount DECIMAL(18,2) NOT NULL, TaxAmount DECIMAL(18,2) NOT NULL, TotalAmount DECIMAL(18,2) NOT NULL,
  DueDate DATE NULL, InventoryAccountId BIGINT NOT NULL, InputTaxAccountId BIGINT NOT NULL, PayableAccountId BIGINT NOT NULL, CreatedBy BIGINT NULL, CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PurchaseInvoice_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_PurchaseInvoice_Order FOREIGN KEY(PurchaseOrderId) REFERENCES dbo.PurchaseOrder(Id),
  CONSTRAINT FK_PurchaseInvoice_InventoryAccount FOREIGN KEY(InventoryAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_PurchaseInvoice_InputTaxAccount FOREIGN KEY(InputTaxAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_PurchaseInvoice_PayableAccount FOREIGN KEY(PayableAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT CK_PurchaseInvoice_Amounts CHECK(BilledQuantity>0 AND Rate>=0 AND GstPercent BETWEEN 0 AND 100 AND TaxableAmount>=0 AND TaxAmount>=0 AND TotalAmount=TaxableAmount+TaxAmount),
  CONSTRAINT UQ_PurchaseInvoice_OrderNumber UNIQUE(PurchaseOrderId,InvoiceNumber)
 );
 CREATE INDEX IX_PurchaseInvoice_Due ON dbo.PurchaseInvoice(DueDate,Id);
END;
GO
IF COL_LENGTH(N'dbo.PurchaseInvoice',N'InventoryAccountId') IS NULL ALTER TABLE dbo.PurchaseInvoice ADD InventoryAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.PurchaseInvoice',N'InputTaxAccountId') IS NULL ALTER TABLE dbo.PurchaseInvoice ADD InputTaxAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.PurchaseInvoice',N'PayableAccountId') IS NULL ALTER TABLE dbo.PurchaseInvoice ADD PayableAccountId BIGINT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.PurchaseInvoice') AND name=N'FK_PurchaseInvoice_InventoryAccount') ALTER TABLE dbo.PurchaseInvoice ADD CONSTRAINT FK_PurchaseInvoice_InventoryAccount FOREIGN KEY(InventoryAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.PurchaseInvoice') AND name=N'FK_PurchaseInvoice_InputTaxAccount') ALTER TABLE dbo.PurchaseInvoice ADD CONSTRAINT FK_PurchaseInvoice_InputTaxAccount FOREIGN KEY(InputTaxAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.PurchaseInvoice') AND name=N'FK_PurchaseInvoice_PayableAccount') ALTER TABLE dbo.PurchaseInvoice ADD CONSTRAINT FK_PurchaseInvoice_PayableAccount FOREIGN KEY(PayableAccountId) REFERENCES dbo.ChartOfAccount(Id);
GO
