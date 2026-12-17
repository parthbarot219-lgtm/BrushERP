SET XACT_ABORT ON;
GO

IF OBJECT_ID(N'dbo.RawMaterial', N'U') IS NULL
   OR OBJECT_ID(N'dbo.FinishedProduct', N'U') IS NULL
   OR OBJECT_ID(N'dbo.Supplier', N'U') IS NULL
    THROW 51000, N'Create RawMaterial, FinishedProduct, and Supplier tables before this migration.', 1;
GO

IF OBJECT_ID(N'dbo.RawMaterialCategory', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.RawMaterialCategory
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RawMaterialCategory PRIMARY KEY,
        Name NVARCHAR(40) NOT NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_RawMaterialCategory_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_RawMaterialCategory_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_RawMaterialCategory_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT CK_RawMaterialCategory_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE UNIQUE INDEX UX_RawMaterialCategory_Name ON dbo.RawMaterialCategory(Name) WHERE IsDeleted=0;
END;
GO

IF OBJECT_ID(N'dbo.RawMaterialSubcategory', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.RawMaterialSubcategory
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RawMaterialSubcategory PRIMARY KEY,
        CategoryId BIGINT NOT NULL,
        Name NVARCHAR(100) NOT NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_RawMaterialSubcategory_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_RawMaterialSubcategory_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_RawMaterialSubcategory_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT FK_RawMaterialSubcategory_Category FOREIGN KEY(CategoryId) REFERENCES dbo.RawMaterialCategory(Id),
        CONSTRAINT UQ_RawMaterialSubcategory_Id_Category UNIQUE(Id,CategoryId),
        CONSTRAINT CK_RawMaterialSubcategory_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE UNIQUE INDEX UX_RawMaterialSubcategory_Category_Name ON dbo.RawMaterialSubcategory(CategoryId,Name) WHERE IsDeleted=0;
END;
GO

IF OBJECT_ID(N'dbo.FinalProductCategory', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.FinalProductCategory
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FinalProductCategory PRIMARY KEY,
        Name NVARCHAR(50) NOT NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_FinalProductCategory_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_FinalProductCategory_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_FinalProductCategory_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT CK_FinalProductCategory_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE UNIQUE INDEX UX_FinalProductCategory_Name ON dbo.FinalProductCategory(Name) WHERE IsDeleted=0;
END;
GO

IF OBJECT_ID(N'dbo.FinalProductSubcategory', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.FinalProductSubcategory
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FinalProductSubcategory PRIMARY KEY,
        CategoryId BIGINT NOT NULL,
        Name NVARCHAR(100) NOT NULL,
        Status NVARCHAR(12) NOT NULL CONSTRAINT DF_FinalProductSubcategory_Status DEFAULT(N'Active'),
        IsDeleted BIT NOT NULL CONSTRAINT DF_FinalProductSubcategory_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_FinalProductSubcategory_CreatedAt DEFAULT(SYSUTCDATETIME()),
        UpdatedBy BIGINT NULL,
        UpdatedAt DATETIME2(3) NULL,
        CONSTRAINT FK_FinalProductSubcategory_Category FOREIGN KEY(CategoryId) REFERENCES dbo.FinalProductCategory(Id),
        CONSTRAINT UQ_FinalProductSubcategory_Id_Category UNIQUE(Id,CategoryId),
        CONSTRAINT CK_FinalProductSubcategory_Status CHECK(Status IN(N'Active',N'Inactive'))
    );
    CREATE UNIQUE INDEX UX_FinalProductSubcategory_Category_Name ON dbo.FinalProductSubcategory(CategoryId,Name) WHERE IsDeleted=0;
END;
GO

INSERT dbo.RawMaterialCategory(Name)
SELECT DISTINCT LTRIM(RTRIM(rm.Category))
FROM dbo.RawMaterial AS rm
WHERE NULLIF(LTRIM(RTRIM(rm.Category)),N'') IS NOT NULL
  AND NOT EXISTS
  (
      SELECT 1 FROM dbo.RawMaterialCategory AS c
      WHERE c.Name=LTRIM(RTRIM(rm.Category)) AND c.IsDeleted=0
  );
GO

INSERT dbo.FinalProductCategory(Name)
SELECT DISTINCT LTRIM(RTRIM(p.Category))
FROM dbo.FinishedProduct AS p
WHERE NULLIF(LTRIM(RTRIM(p.Category)),N'') IS NOT NULL
  AND NOT EXISTS
  (
      SELECT 1 FROM dbo.FinalProductCategory AS c
      WHERE c.Name=LTRIM(RTRIM(p.Category)) AND c.IsDeleted=0
  );
GO

IF COL_LENGTH(N'dbo.RawMaterial', N'CategoryId') IS NULL
    ALTER TABLE dbo.RawMaterial ADD CategoryId BIGINT NULL;
IF COL_LENGTH(N'dbo.RawMaterial', N'SubcategoryId') IS NULL
    ALTER TABLE dbo.RawMaterial ADD SubcategoryId BIGINT NULL;
IF COL_LENGTH(N'dbo.RawMaterial', N'PreferredSupplierId') IS NULL
    ALTER TABLE dbo.RawMaterial ADD PreferredSupplierId BIGINT NULL;
IF COL_LENGTH(N'dbo.FinishedProduct', N'CategoryId') IS NULL
    ALTER TABLE dbo.FinishedProduct ADD CategoryId BIGINT NULL;
IF COL_LENGTH(N'dbo.FinishedProduct', N'SubcategoryId') IS NULL
    ALTER TABLE dbo.FinishedProduct ADD SubcategoryId BIGINT NULL;
GO

UPDATE rm
SET CategoryId=c.Id
FROM dbo.RawMaterial AS rm
JOIN dbo.RawMaterialCategory AS c ON c.Name=LTRIM(RTRIM(rm.Category)) AND c.IsDeleted=0
WHERE rm.CategoryId IS NULL;

UPDATE p
SET CategoryId=c.Id
FROM dbo.FinishedProduct AS p
JOIN dbo.FinalProductCategory AS c ON c.Name=LTRIM(RTRIM(p.Category)) AND c.IsDeleted=0
WHERE p.CategoryId IS NULL;

;WITH UniqueSupplier AS
(
    SELECT Name, MIN(Id) AS Id
    FROM dbo.Supplier
    WHERE IsDeleted=0
    GROUP BY Name
    HAVING COUNT_BIG(1)=1
)
UPDATE rm
SET PreferredSupplierId=s.Id
FROM dbo.RawMaterial AS rm
JOIN UniqueSupplier AS s ON s.Name=LTRIM(RTRIM(rm.PreferredSupplier))
WHERE rm.PreferredSupplierId IS NULL
  AND NULLIF(LTRIM(RTRIM(rm.PreferredSupplier)),N'') IS NOT NULL;
GO

IF EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE CategoryId IS NULL)
    THROW 51001, N'Raw material category migration could not map every existing category.', 1;
IF EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE CategoryId IS NULL)
    THROW 51002, N'Final product category migration could not map every existing category.', 1;

IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.RawMaterial') AND name=N'CK_RawMaterial_Category')
    ALTER TABLE dbo.RawMaterial DROP CONSTRAINT CK_RawMaterial_Category;
IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.FinishedProduct') AND name=N'CK_FinishedProduct_Category')
    ALTER TABLE dbo.FinishedProduct DROP CONSTRAINT CK_FinishedProduct_Category;

ALTER TABLE dbo.RawMaterial ALTER COLUMN CategoryId BIGINT NOT NULL;
ALTER TABLE dbo.FinishedProduct ALTER COLUMN CategoryId BIGINT NOT NULL;
GO

IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.RawMaterial') AND name=N'FK_RawMaterial_Category')
    ALTER TABLE dbo.RawMaterial ADD CONSTRAINT FK_RawMaterial_Category FOREIGN KEY(CategoryId) REFERENCES dbo.RawMaterialCategory(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.RawMaterial') AND name=N'FK_RawMaterial_Subcategory_Category')
    ALTER TABLE dbo.RawMaterial ADD CONSTRAINT FK_RawMaterial_Subcategory_Category FOREIGN KEY(SubcategoryId,CategoryId) REFERENCES dbo.RawMaterialSubcategory(Id,CategoryId);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.RawMaterial') AND name=N'FK_RawMaterial_PreferredSupplier')
    ALTER TABLE dbo.RawMaterial ADD CONSTRAINT FK_RawMaterial_PreferredSupplier FOREIGN KEY(PreferredSupplierId) REFERENCES dbo.Supplier(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.FinishedProduct') AND name=N'FK_FinishedProduct_Category')
    ALTER TABLE dbo.FinishedProduct ADD CONSTRAINT FK_FinishedProduct_Category FOREIGN KEY(CategoryId) REFERENCES dbo.FinalProductCategory(Id);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE parent_object_id=OBJECT_ID(N'dbo.FinishedProduct') AND name=N'FK_FinishedProduct_Subcategory_Category')
    ALTER TABLE dbo.FinishedProduct ADD CONSTRAINT FK_FinishedProduct_Subcategory_Category FOREIGN KEY(SubcategoryId,CategoryId) REFERENCES dbo.FinalProductSubcategory(Id,CategoryId);
GO

IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.RawMaterial') AND name=N'IX_RawMaterial_Category_Subcategory')
    CREATE INDEX IX_RawMaterial_Category_Subcategory ON dbo.RawMaterial(CategoryId,SubcategoryId) WHERE IsDeleted=0;
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.FinishedProduct') AND name=N'IX_FinishedProduct_Category_Subcategory')
    CREATE INDEX IX_FinishedProduct_Category_Subcategory ON dbo.FinishedProduct(CategoryId,SubcategoryId) WHERE IsDeleted=0;
GO

IF OBJECT_ID(N'dbo.JobCard', N'U') IS NOT NULL
BEGIN
    IF COL_LENGTH(N'dbo.JobCard', N'CreationType') IS NULL
        ALTER TABLE dbo.JobCard ADD CreationType NVARCHAR(20) NOT NULL
            CONSTRAINT DF_JobCard_CreationType DEFAULT(N'Automatic');
    IF NOT EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.JobCard') AND name=N'CK_JobCard_CreationType')
        ALTER TABLE dbo.JobCard ADD CONSTRAINT CK_JobCard_CreationType CHECK(CreationType IN(N'Manual',N'Automatic'));
END;
GO
