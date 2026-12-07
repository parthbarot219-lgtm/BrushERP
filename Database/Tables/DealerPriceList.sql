IF OBJECT_ID(N'dbo.DealerPriceList', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DealerPriceList
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DealerPriceList PRIMARY KEY,
        CustomerId BIGINT NOT NULL,
        ProductId BIGINT NOT NULL,
        Rate DECIMAL(18,4) NOT NULL,
        DiscountPercent DECIMAL(7,3) NOT NULL CONSTRAINT DF_DealerPriceList_Discount DEFAULT(0),
        ValidFrom DATE NOT NULL,
        ValidUntil DATE NOT NULL,
        Remarks NVARCHAR(500) NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_DealerPriceList_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_DealerPriceList_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_DealerPriceList_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT FK_DealerPriceList_Customer FOREIGN KEY(CustomerId) REFERENCES dbo.DealerCustomer(Id),
        CONSTRAINT FK_DealerPriceList_Product FOREIGN KEY(ProductId) REFERENCES dbo.FinishedProduct(Id),
        CONSTRAINT CK_DealerPriceList_Values CHECK(Rate>=0 AND DiscountPercent BETWEEN 0 AND 100 AND ValidUntil>=ValidFrom),
        CONSTRAINT CK_DealerPriceList_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE UNIQUE INDEX UQ_DealerPriceList_CustomerProductDates
        ON dbo.DealerPriceList(CustomerId,ProductId,ValidFrom,ValidUntil);
    CREATE INDEX IX_DealerPriceList_Customer
        ON dbo.DealerPriceList(CustomerId,ProductId,ValidFrom,ValidUntil) WHERE IsDeleted=0;
END;
GO
