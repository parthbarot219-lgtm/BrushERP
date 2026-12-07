IF OBJECT_ID(N'dbo.PurchaseReturn',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.PurchaseReturn
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PurchaseReturn PRIMARY KEY,
  ReturnDate DATE NOT NULL,PurchaseOrderId BIGINT NOT NULL,PurchaseInvoiceId BIGINT NULL,Quantity DECIMAL(18,3) NOT NULL,Reason NVARCHAR(20) NOT NULL,
  Rate DECIMAL(18,4) NOT NULL,GstPercent DECIMAL(5,2) NOT NULL,TaxableAmount DECIMAL(18,2) NOT NULL,TaxAmount DECIMAL(18,2) NOT NULL,DebitAmount DECIMAL(18,2) NOT NULL,
  Remarks NVARCHAR(500) NULL,MovementId BIGINT NULL,InventoryAccountId BIGINT NOT NULL,InputTaxAccountId BIGINT NOT NULL,PayableAccountId BIGINT NOT NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PurchaseReturn_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_PurchaseReturn_Order FOREIGN KEY(PurchaseOrderId) REFERENCES dbo.PurchaseOrder(Id),
  CONSTRAINT FK_PurchaseReturn_Invoice FOREIGN KEY(PurchaseInvoiceId) REFERENCES dbo.PurchaseInvoice(Id),
  CONSTRAINT FK_PurchaseReturn_Movement FOREIGN KEY(MovementId) REFERENCES dbo.RawMaterialMovement(Id),
  CONSTRAINT FK_PurchaseReturn_InventoryAccount FOREIGN KEY(InventoryAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_PurchaseReturn_InputTaxAccount FOREIGN KEY(InputTaxAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_PurchaseReturn_PayableAccount FOREIGN KEY(PayableAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT CK_PurchaseReturn_Reason CHECK(Reason IN(N'Quality',N'Damaged',N'Wrong item',N'Excess')),
  CONSTRAINT CK_PurchaseReturn_Amounts CHECK(Quantity>0 AND Rate>=0 AND GstPercent BETWEEN 0 AND 100 AND TaxableAmount>=0 AND TaxAmount>=0 AND DebitAmount=TaxableAmount+TaxAmount)
 );
 CREATE INDEX IX_PurchaseReturn_Order ON dbo.PurchaseReturn(PurchaseOrderId,ReturnDate,Id);
END;
GO
IF COL_LENGTH(N'dbo.PurchaseReturn',N'InventoryAccountId') IS NULL ALTER TABLE dbo.PurchaseReturn ADD InventoryAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.PurchaseReturn',N'InputTaxAccountId') IS NULL ALTER TABLE dbo.PurchaseReturn ADD InputTaxAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.PurchaseReturn',N'PayableAccountId') IS NULL ALTER TABLE dbo.PurchaseReturn ADD PayableAccountId BIGINT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.PurchaseReturn') AND name=N'FK_PurchaseReturn_InventoryAccount') ALTER TABLE dbo.PurchaseReturn ADD CONSTRAINT FK_PurchaseReturn_InventoryAccount FOREIGN KEY(InventoryAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.PurchaseReturn') AND name=N'FK_PurchaseReturn_InputTaxAccount') ALTER TABLE dbo.PurchaseReturn ADD CONSTRAINT FK_PurchaseReturn_InputTaxAccount FOREIGN KEY(InputTaxAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.PurchaseReturn') AND name=N'FK_PurchaseReturn_PayableAccount') ALTER TABLE dbo.PurchaseReturn ADD CONSTRAINT FK_PurchaseReturn_PayableAccount FOREIGN KEY(PayableAccountId) REFERENCES dbo.ChartOfAccount(Id);
GO
