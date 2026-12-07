IF OBJECT_ID(N'dbo.SalesReturn',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.SalesReturn
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_SalesReturn PRIMARY KEY,
  ReturnDate DATE NOT NULL,CreditNoteNumber AS (N'CN-'+CONVERT(NVARCHAR(4),DATEPART(YEAR,ReturnDate))+N'-'+RIGHT(N'00000000'+CONVERT(NVARCHAR(20),Id),8)) PERSISTED,
  DeliveryChallanId BIGINT NOT NULL,SalesInvoiceId BIGINT NOT NULL,CustomerId BIGINT NOT NULL,ProductId BIGINT NOT NULL,
  Quantity DECIMAL(18,3) NOT NULL,Condition NVARCHAR(10) NOT NULL,Reason NVARCHAR(20) NOT NULL,
  Subtotal DECIMAL(18,2) NOT NULL,DiscountAmount DECIMAL(18,2) NOT NULL,TaxableValue DECIMAL(18,2) NOT NULL,
  CgstAmount DECIMAL(18,2) NOT NULL,SgstAmount DECIMAL(18,2) NOT NULL,IgstAmount DECIMAL(18,2) NOT NULL,CreditAmount DECIMAL(18,2) NOT NULL,
  MovementId BIGINT NOT NULL,ReceivableAccountId BIGINT NOT NULL,SalesAccountId BIGINT NOT NULL,TaxAccountId BIGINT NOT NULL,Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_SalesReturn_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_SalesReturn_Challan FOREIGN KEY(DeliveryChallanId) REFERENCES dbo.DeliveryChallan(Id),
  CONSTRAINT FK_SalesReturn_Invoice FOREIGN KEY(SalesInvoiceId) REFERENCES dbo.SalesInvoice(Id),
  CONSTRAINT FK_SalesReturn_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT FK_SalesReturn_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
  CONSTRAINT FK_SalesReturn_Movement FOREIGN KEY(MovementId) REFERENCES dbo.FinishedGoodsMovement(Id),
  CONSTRAINT FK_SalesReturn_ReceivableAccount FOREIGN KEY(ReceivableAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_SalesReturn_SalesAccount FOREIGN KEY(SalesAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_SalesReturn_TaxAccount FOREIGN KEY(TaxAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT UQ_SalesReturn_Movement UNIQUE(MovementId),
  CONSTRAINT UQ_SalesReturn_CreditNote UNIQUE(CreditNoteNumber),
  CONSTRAINT CK_SalesReturn_Condition CHECK(Condition IN(N'Good',N'Damaged')),
  CONSTRAINT CK_SalesReturn_Reason CHECK(Reason IN(N'Quality',N'Damaged',N'Wrong item',N'Excess',N'Other')),
  CONSTRAINT CK_SalesReturn_Amounts CHECK(Quantity>0 AND Subtotal>=0 AND DiscountAmount>=0 AND TaxableValue>=0 AND CgstAmount>=0 AND SgstAmount>=0 AND IgstAmount>=0 AND CreditAmount=TaxableValue+CgstAmount+SgstAmount+IgstAmount)
 );
 CREATE INDEX IX_SalesReturn_Date ON dbo.SalesReturn(ReturnDate DESC,Id DESC);
 CREATE INDEX IX_SalesReturn_Invoice ON dbo.SalesReturn(SalesInvoiceId,Id);
END;
GO
IF COL_LENGTH(N'dbo.SalesReturn',N'ReceivableAccountId') IS NULL ALTER TABLE dbo.SalesReturn ADD ReceivableAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.SalesReturn',N'SalesAccountId') IS NULL ALTER TABLE dbo.SalesReturn ADD SalesAccountId BIGINT NULL;
IF COL_LENGTH(N'dbo.SalesReturn',N'TaxAccountId') IS NULL ALTER TABLE dbo.SalesReturn ADD TaxAccountId BIGINT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesReturn') AND name=N'FK_SalesReturn_ReceivableAccount') ALTER TABLE dbo.SalesReturn ADD CONSTRAINT FK_SalesReturn_ReceivableAccount FOREIGN KEY(ReceivableAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesReturn') AND name=N'FK_SalesReturn_SalesAccount') ALTER TABLE dbo.SalesReturn ADD CONSTRAINT FK_SalesReturn_SalesAccount FOREIGN KEY(SalesAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.SalesReturn') AND name=N'FK_SalesReturn_TaxAccount') ALTER TABLE dbo.SalesReturn ADD CONSTRAINT FK_SalesReturn_TaxAccount FOREIGN KEY(TaxAccountId) REFERENCES dbo.ChartOfAccount(Id);
GO
