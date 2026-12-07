IF OBJECT_ID(N'dbo.PaymentFollowUp', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PaymentFollowUp
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PaymentFollowUp PRIMARY KEY,
        CustomerId BIGINT NOT NULL,
        FollowUpDate DATE NOT NULL,
        PromisedDate DATE NOT NULL,
        PromisedAmount DECIMAL(18,2) NOT NULL,
        Note NVARCHAR(500) NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_PaymentFollowUp_Status DEFAULT(N'Open'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_PaymentFollowUp_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PaymentFollowUp_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT FK_PaymentFollowUp_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
        CONSTRAINT CK_PaymentFollowUp_Amount CHECK(PromisedAmount>=0),
        CONSTRAINT CK_PaymentFollowUp_Status CHECK(Status IN(N'Open',N'Done'))
    );
    CREATE INDEX IX_PaymentFollowUp_CustomerDate
        ON dbo.PaymentFollowUp(CustomerId,PromisedDate,Status) WHERE IsDeleted=0;
END;
GO
