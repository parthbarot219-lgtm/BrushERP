IF OBJECT_ID(N'dbo.DealerCustomer', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DealerCustomer
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DealerCustomer PRIMARY KEY,
        Code NVARCHAR(50) NOT NULL,
        BusinessName NVARCHAR(160) NOT NULL,
        ContactPerson NVARCHAR(120) NULL,
        Mobile NVARCHAR(25) NULL,
        Whatsapp NVARCHAR(25) NULL,
        Email NVARCHAR(254) NULL,
        Gstin NVARCHAR(20) NULL,
        State NVARCHAR(80) NULL,
        City NVARCHAR(80) NULL,
        Address NVARCHAR(300) NULL,
        CreditLimit DECIMAL(18,2) NOT NULL CONSTRAINT DF_DealerCustomer_CreditLimit DEFAULT(0),
        PaymentTerms NVARCHAR(25) NOT NULL,
        Category NVARCHAR(24) NOT NULL,
        OpeningBalance DECIMAL(18,2) NOT NULL CONSTRAINT DF_DealerCustomer_OpeningBalance DEFAULT(0),
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_DealerCustomer_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_DealerCustomer_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_DealerCustomer_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT UQ_DealerCustomer_Code UNIQUE(Code),
        CONSTRAINT CK_DealerCustomer_Limit CHECK(CreditLimit>=0),
        CONSTRAINT CK_DealerCustomer_PaymentTerms CHECK(PaymentTerms IN(N'Advance',N'Cash on delivery',N'7 days',N'15 days',N'30 days',N'45 days')),
        CONSTRAINT CK_DealerCustomer_Category CHECK(Category IN(N'Dealer',N'Distributor',N'Retail Customer')),
        CONSTRAINT CK_DealerCustomer_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE INDEX IX_DealerCustomer_BusinessName ON dbo.DealerCustomer(BusinessName) INCLUDE(Code,Category,Status) WHERE IsDeleted=0;
END;
GO
