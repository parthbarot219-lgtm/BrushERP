IF OBJECT_ID(N'dbo.AccountingVoucher',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.AccountingVoucher
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_AccountingVoucher PRIMARY KEY,
  VoucherDate DATE NOT NULL,VoucherNumber AS (N'VCH-'+CONVERT(NVARCHAR(4),DATEPART(YEAR,VoucherDate))+N'-'+RIGHT(N'00000000'+CONVERT(NVARCHAR(20),Id),8)) PERSISTED,
  VoucherType NVARCHAR(16) NOT NULL,DebitAccountId BIGINT NOT NULL,CreditAccountId BIGINT NOT NULL,Amount DECIMAL(18,2) NOT NULL,
  PartyType NVARCHAR(10) NULL,CustomerId BIGINT NULL,SupplierId BIGINT NULL,PartySide NVARCHAR(6) NULL,
  Narration NVARCHAR(300) NOT NULL,Reference NVARCHAR(120) NULL,SourceModule NVARCHAR(30) NULL,SourceRecordId BIGINT NULL,SourceComponent NVARCHAR(30) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_AccountingVoucher_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_AccountingVoucher_DebitAccount FOREIGN KEY(DebitAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_AccountingVoucher_CreditAccount FOREIGN KEY(CreditAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_AccountingVoucher_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
  CONSTRAINT FK_AccountingVoucher_Supplier FOREIGN KEY(SupplierId) REFERENCES dbo.Supplier(Id),
  CONSTRAINT UQ_AccountingVoucher_Number UNIQUE(VoucherNumber),
  CONSTRAINT CK_AccountingVoucher_Type CHECK(VoucherType IN(N'Journal',N'Payment',N'Receipt',N'Contra',N'Purchase',N'Sales',N'Debit Note',N'Credit Note')),
  CONSTRAINT CK_AccountingVoucher_Amount CHECK(Amount>0 AND DebitAccountId<>CreditAccountId),
  CONSTRAINT CK_AccountingVoucher_Party CHECK((PartyType IS NULL AND CustomerId IS NULL AND SupplierId IS NULL AND PartySide IS NULL) OR (PartyType=N'Customer' AND CustomerId IS NOT NULL AND SupplierId IS NULL AND PartySide IN(N'Debit',N'Credit')) OR (PartyType=N'Supplier' AND SupplierId IS NOT NULL AND CustomerId IS NULL AND PartySide IN(N'Debit',N'Credit'))),
  CONSTRAINT CK_AccountingVoucher_Source CHECK((SourceModule IS NULL AND SourceRecordId IS NULL AND SourceComponent IS NULL) OR (SourceModule IS NOT NULL AND SourceRecordId IS NOT NULL AND SourceComponent IS NOT NULL))
 );
 CREATE INDEX IX_AccountingVoucher_Date ON dbo.AccountingVoucher(VoucherDate DESC,Id DESC);
 CREATE INDEX IX_AccountingVoucher_DebitAccount ON dbo.AccountingVoucher(DebitAccountId,VoucherDate,Id) INCLUDE(CreditAccountId,Amount);
 CREATE INDEX IX_AccountingVoucher_CreditAccount ON dbo.AccountingVoucher(CreditAccountId,VoucherDate,Id) INCLUDE(DebitAccountId,Amount);
 CREATE INDEX IX_AccountingVoucher_Customer ON dbo.AccountingVoucher(CustomerId,VoucherDate,Id) WHERE CustomerId IS NOT NULL;
 CREATE INDEX IX_AccountingVoucher_Supplier ON dbo.AccountingVoucher(SupplierId,VoucherDate,Id) WHERE SupplierId IS NOT NULL;
 CREATE UNIQUE INDEX UX_AccountingVoucher_Source ON dbo.AccountingVoucher(SourceModule,SourceRecordId,SourceComponent) WHERE SourceModule IS NOT NULL;
END;
GO
IF COL_LENGTH(N'dbo.AccountingVoucher',N'SourceModule') IS NULL ALTER TABLE dbo.AccountingVoucher ADD SourceModule NVARCHAR(30) NULL;
GO
IF COL_LENGTH(N'dbo.AccountingVoucher',N'SourceRecordId') IS NULL ALTER TABLE dbo.AccountingVoucher ADD SourceRecordId BIGINT NULL;
GO
IF COL_LENGTH(N'dbo.AccountingVoucher',N'SourceComponent') IS NULL ALTER TABLE dbo.AccountingVoucher ADD SourceComponent NVARCHAR(30) NULL;
GO
UPDATE dbo.AccountingVoucher SET SourceComponent=N'Primary' WHERE SourceModule IS NOT NULL AND SourceComponent IS NULL;
IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.AccountingVoucher') AND name=N'CK_AccountingVoucher_Source') ALTER TABLE dbo.AccountingVoucher DROP CONSTRAINT CK_AccountingVoucher_Source;
ALTER TABLE dbo.AccountingVoucher ADD CONSTRAINT CK_AccountingVoucher_Source CHECK((SourceModule IS NULL AND SourceRecordId IS NULL AND SourceComponent IS NULL) OR (SourceModule IS NOT NULL AND SourceRecordId IS NOT NULL AND SourceComponent IS NOT NULL));
GO
IF EXISTS(SELECT 1 FROM sys.indexes i WHERE i.object_id=OBJECT_ID(N'dbo.AccountingVoucher') AND i.name=N'UX_AccountingVoucher_Source' AND NOT EXISTS(SELECT 1 FROM sys.index_columns ic JOIN sys.columns c ON c.object_id=ic.object_id AND c.column_id=ic.column_id WHERE ic.object_id=i.object_id AND ic.index_id=i.index_id AND c.name=N'SourceComponent')) DROP INDEX UX_AccountingVoucher_Source ON dbo.AccountingVoucher;
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.AccountingVoucher') AND name=N'UX_AccountingVoucher_Source') CREATE UNIQUE INDEX UX_AccountingVoucher_Source ON dbo.AccountingVoucher(SourceModule,SourceRecordId,SourceComponent) WHERE SourceModule IS NOT NULL;
GO
