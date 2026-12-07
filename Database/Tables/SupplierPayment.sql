IF OBJECT_ID(N'dbo.SupplierPayment',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.SupplierPayment
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SupplierPayment PRIMARY KEY,
  PaymentDate DATE NOT NULL, SupplierId BIGINT NOT NULL, PurchaseInvoiceId BIGINT NULL, Mode NVARCHAR(20) NOT NULL,
  Amount DECIMAL(18,2) NOT NULL, PaymentAccountId BIGINT NOT NULL, PayableAccountId BIGINT NOT NULL, Reference NVARCHAR(120) NULL, Remarks NVARCHAR(500) NULL, CreatedBy BIGINT NULL,
  CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_SupplierPayment_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_SupplierPayment_Supplier FOREIGN KEY(SupplierId) REFERENCES dbo.Supplier(Id),
  CONSTRAINT FK_SupplierPayment_Invoice FOREIGN KEY(PurchaseInvoiceId) REFERENCES dbo.PurchaseInvoice(Id),
  CONSTRAINT FK_SupplierPayment_PaymentAccount FOREIGN KEY(PaymentAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_SupplierPayment_PayableAccount FOREIGN KEY(PayableAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT CK_SupplierPayment_Mode CHECK(Mode IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque')),
  CONSTRAINT CK_SupplierPayment_Amount CHECK(Amount>0 AND PaymentAccountId<>PayableAccountId)
 );
 CREATE INDEX IX_SupplierPayment_Supplier ON dbo.SupplierPayment(SupplierId,PaymentDate,Id);
END;
GO
IF COL_LENGTH(N'dbo.SupplierPayment',N'PaymentAccountId') IS NULL ALTER TABLE dbo.SupplierPayment ADD PaymentAccountId BIGINT NULL;
GO
IF COL_LENGTH(N'dbo.SupplierPayment',N'PayableAccountId') IS NULL ALTER TABLE dbo.SupplierPayment ADD PayableAccountId BIGINT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SupplierPayment') AND name=N'FK_SupplierPayment_PaymentAccount') ALTER TABLE dbo.SupplierPayment ADD CONSTRAINT FK_SupplierPayment_PaymentAccount FOREIGN KEY(PaymentAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SupplierPayment') AND name=N'FK_SupplierPayment_PayableAccount') ALTER TABLE dbo.SupplierPayment ADD CONSTRAINT FK_SupplierPayment_PayableAccount FOREIGN KEY(PayableAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.SupplierPayment') AND name=N'CK_SupplierPayment_DifferentAccounts') ALTER TABLE dbo.SupplierPayment ADD CONSTRAINT CK_SupplierPayment_DifferentAccounts CHECK(PaymentAccountId IS NULL OR PayableAccountId IS NULL OR PaymentAccountId<>PayableAccountId);
GO
