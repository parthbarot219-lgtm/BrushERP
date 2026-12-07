IF OBJECT_ID(N'dbo.WorkerPayment', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.WorkerPayment
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_WorkerPayment PRIMARY KEY,
        WorkerId BIGINT NOT NULL,
        PaymentDate DATE NOT NULL,
        PaymentType NVARCHAR(20) NOT NULL,
        PaymentMode NVARCHAR(20) NOT NULL,
        Amount DECIMAL(18,2) NOT NULL,
        Reference NVARCHAR(120) NULL,
        Remarks NVARCHAR(500) NULL,
        WagesPayableAccountId BIGINT NULL,
        PaymentAccountId BIGINT NULL,
        VoucherId BIGINT NULL,
        IsDeleted BIT NOT NULL CONSTRAINT DF_WorkerPayment_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_WorkerPayment_CreatedAt DEFAULT(SYSUTCDATETIME()),
        CONSTRAINT FK_WorkerPayment_Worker FOREIGN KEY(WorkerId) REFERENCES dbo.Worker(Id),
        CONSTRAINT CK_WorkerPayment_Type CHECK(PaymentType IN(N'Advance',N'Salary',N'Piece Wage')),
        CONSTRAINT CK_WorkerPayment_Mode CHECK(PaymentMode IN(N'Cash',N'Bank Transfer',N'UPI',N'Cheque')),
        CONSTRAINT CK_WorkerPayment_Amount CHECK(Amount>0)
    );
    CREATE INDEX IX_WorkerPayment_WorkerDate ON dbo.WorkerPayment(WorkerId,PaymentDate) WHERE IsDeleted=0;
END;
GO
