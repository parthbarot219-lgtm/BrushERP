IF OBJECT_ID(N'dbo.Expense',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.Expense
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Expense PRIMARY KEY,
  ExpenseDate DATE NOT NULL,ExpenseNumber AS (N'EXP-'+CONVERT(NVARCHAR(4),DATEPART(YEAR,ExpenseDate))+N'-'+RIGHT(N'00000000'+CONVERT(NVARCHAR(20),Id),8)) PERSISTED,
  Category NVARCHAR(80) NOT NULL,PaymentMode NVARCHAR(20) NOT NULL,Amount DECIMAL(18,2) NOT NULL,Note NVARCHAR(500) NULL,ExpenseAccountId BIGINT NOT NULL,PaymentAccountId BIGINT NOT NULL,
  CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_Expense_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT UQ_Expense_Number UNIQUE(ExpenseNumber),
  CONSTRAINT FK_Expense_ExpenseAccount FOREIGN KEY(ExpenseAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT FK_Expense_PaymentAccount FOREIGN KEY(PaymentAccountId) REFERENCES dbo.ChartOfAccount(Id),
  CONSTRAINT CK_Expense_DifferentAccounts CHECK(ExpenseAccountId<>PaymentAccountId),
  CONSTRAINT CK_Expense_Category CHECK(LEN(LTRIM(RTRIM(Category)))>0),
  CONSTRAINT CK_Expense_PaymentMode CHECK(PaymentMode IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque')),
  CONSTRAINT CK_Expense_Amount CHECK(Amount>0)
 );
 CREATE INDEX IX_Expense_Date ON dbo.Expense(ExpenseDate DESC,Id DESC);
 CREATE INDEX IX_Expense_Category ON dbo.Expense(Category,ExpenseDate DESC) INCLUDE(Amount,PaymentMode);
END;
GO
IF COL_LENGTH(N'dbo.Expense',N'ExpenseAccountId') IS NULL ALTER TABLE dbo.Expense ADD ExpenseAccountId BIGINT NULL;
GO
IF COL_LENGTH(N'dbo.Expense',N'PaymentAccountId') IS NULL ALTER TABLE dbo.Expense ADD PaymentAccountId BIGINT NULL;
GO
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.Expense') AND name=N'FK_Expense_ExpenseAccount') ALTER TABLE dbo.Expense ADD CONSTRAINT FK_Expense_ExpenseAccount FOREIGN KEY(ExpenseAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.Expense') AND name=N'FK_Expense_PaymentAccount') ALTER TABLE dbo.Expense ADD CONSTRAINT FK_Expense_PaymentAccount FOREIGN KEY(PaymentAccountId) REFERENCES dbo.ChartOfAccount(Id);
IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.Expense') AND name=N'CK_Expense_DifferentAccounts') ALTER TABLE dbo.Expense ADD CONSTRAINT CK_Expense_DifferentAccounts CHECK(ExpenseAccountId IS NULL OR PaymentAccountId IS NULL OR ExpenseAccountId<>PaymentAccountId);
GO
