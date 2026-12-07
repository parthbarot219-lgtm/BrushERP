IF OBJECT_ID(N'dbo.SalesReceipt',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.SalesReceipt
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SalesReceipt PRIMARY KEY,
  ReceiptDate DATE NOT NULL,ReceiptNumber AS (N'RCT-'+CONVERT(NVARCHAR(4),DATEPART(YEAR,ReceiptDate))+N'-'+RIGHT(N'00000000'+CONVERT(NVARCHAR(20),Id),8)) PERSISTED,
  CustomerId BIGINT NOT NULL,PaymentMode NVARCHAR(20) NOT NULL,Amount DECIMAL(18,2) NOT NULL,PaymentAccountId BIGINT NOT NULL,ReceivableAccountId BIGINT NOT NULL,Reference NVARCHAR(120) NULL,Remarks NVARCHAR(500) NULL,
  CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_SalesReceipt_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_SalesReceipt_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT FK_SalesReceipt_PaymentAccount FOREIGN KEY(PaymentAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_SalesReceipt_ReceivableAccount FOREIGN KEY(ReceivableAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT UQ_SalesReceipt_Number UNIQUE(ReceiptNumber),
  CONSTRAINT CK_SalesReceipt_Mode CHECK(PaymentMode IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque')),
  CONSTRAINT CK_SalesReceipt_Amount CHECK(Amount>0 AND PaymentAccountId<>ReceivableAccountId)
 );
 CREATE INDEX IX_SalesReceipt_Date ON dbo.SalesReceipt(ReceiptDate DESC,Id DESC);
 CREATE INDEX IX_SalesReceipt_Customer ON dbo.SalesReceipt(CustomerId,ReceiptDate DESC);
END;
GO
IF COL_LENGTH(N'dbo.SalesReceipt',N'PaymentAccountId') IS NULL ALTER TABLE dbo.SalesReceipt ADD PaymentAccountId BIGINT NULL;
GO
IF COL_LENGTH(N'dbo.SalesReceipt',N'ReceivableAccountId') IS NULL ALTER TABLE dbo.SalesReceipt ADD ReceivableAccountId BIGINT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesReceipt') AND name=N'FK_SalesReceipt_PaymentAccount') ALTER TABLE dbo.SalesReceipt ADD CONSTRAINT FK_SalesReceipt_PaymentAccount FOREIGN KEY(PaymentAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesReceipt') AND name=N'FK_SalesReceipt_ReceivableAccount') ALTER TABLE dbo.SalesReceipt ADD CONSTRAINT FK_SalesReceipt_ReceivableAccount FOREIGN KEY(ReceivableAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.SalesReceipt') AND name=N'CK_SalesReceipt_DifferentAccounts') ALTER TABLE dbo.SalesReceipt ADD CONSTRAINT CK_SalesReceipt_DifferentAccounts CHECK(PaymentAccountId IS NULL OR ReceivableAccountId IS NULL OR PaymentAccountId<>ReceivableAccountId);
GO
