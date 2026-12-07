/* BrushERP role-wise module permissions: additive Step 1 migration */

IF OBJECT_ID(N'dbo.RoleDefinition',N'U') IS NULL
CREATE TABLE dbo.RoleDefinition
(
 Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RoleDefinition PRIMARY KEY,
 Name NVARCHAR(80) NOT NULL,
 IsAdmin BIT NOT NULL CONSTRAINT DF_RoleDefinition_IsAdmin DEFAULT(0),
 IsActive BIT NOT NULL CONSTRAINT DF_RoleDefinition_IsActive DEFAULT(1),
 IsDeleted BIT NOT NULL CONSTRAINT DF_RoleDefinition_IsDeleted DEFAULT(0),
 CreatedBy BIGINT NULL,
 CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_RoleDefinition_CreatedAt DEFAULT(SYSUTCDATETIME()),
 UpdatedBy BIGINT NULL,
 UpdatedAt DATETIME2(3) NULL,
 CONSTRAINT UQ_RoleDefinition_Name UNIQUE(Name)
);
GO

IF OBJECT_ID(N'dbo.RoleModulePermission',N'U') IS NULL
CREATE TABLE dbo.RoleModulePermission
(
 Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RoleModulePermission PRIMARY KEY,
 RoleId BIGINT NOT NULL,
 ModuleKey NVARCHAR(80) NOT NULL,
 CanView BIT NOT NULL CONSTRAINT DF_RoleModulePermission_View DEFAULT(0),
 CanAdd BIT NOT NULL CONSTRAINT DF_RoleModulePermission_Add DEFAULT(0),
 CanEdit BIT NOT NULL CONSTRAINT DF_RoleModulePermission_Edit DEFAULT(0),
 CanDelete BIT NOT NULL CONSTRAINT DF_RoleModulePermission_Delete DEFAULT(0),
 CanPrint BIT NOT NULL CONSTRAINT DF_RoleModulePermission_Print DEFAULT(0),
 CanExport BIT NOT NULL CONSTRAINT DF_RoleModulePermission_Export DEFAULT(0),
 CONSTRAINT FK_RoleModulePermission_Role FOREIGN KEY(RoleId) REFERENCES dbo.RoleDefinition(Id),
 CONSTRAINT UQ_RoleModulePermission_RoleModule UNIQUE(RoleId,ModuleKey)
);
GO

IF OBJECT_ID(N'dbo.RolePreset',N'U') IS NULL
CREATE TABLE dbo.RolePreset
(
 Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RolePreset PRIMARY KEY,
 PresetName NVARCHAR(80) NOT NULL,
 ModuleKey NVARCHAR(80) NOT NULL,
 CanView BIT NOT NULL CONSTRAINT DF_RolePreset_View DEFAULT(0),
 CanAdd BIT NOT NULL CONSTRAINT DF_RolePreset_Add DEFAULT(0),
 CanEdit BIT NOT NULL CONSTRAINT DF_RolePreset_Edit DEFAULT(0),
 CanDelete BIT NOT NULL CONSTRAINT DF_RolePreset_Delete DEFAULT(0),
 CanPrint BIT NOT NULL CONSTRAINT DF_RolePreset_Print DEFAULT(0),
 CanExport BIT NOT NULL CONSTRAINT DF_RolePreset_Export DEFAULT(0),
 CONSTRAINT UQ_RolePreset_NameModule UNIQUE(PresetName,ModuleKey)
);
GO

/* Existing roles, including Owner as the protected Admin role, keep full access initially. */
DECLARE @AdminRoleId BIGINT,@OwnerRoleId BIGINT;
IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE Name=N'Admin')
 INSERT dbo.RoleDefinition(Name,IsAdmin,IsActive) VALUES(N'Admin',1,1);
IF NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition WHERE Name=N'Owner')
 INSERT dbo.RoleDefinition(Name,IsAdmin,IsActive) VALUES(N'Owner',1,1);

INSERT dbo.RoleDefinition(Name,IsAdmin,IsActive)
SELECT Name,0,1 FROM (VALUES
(N'Accountant'),(N'Sales Team'),(N'Sales'),(N'Store Manager'),(N'Store'),
(N'Production Supervisor'),(N'Production'),(N'QC'),(N'Packing'),(N'Worker'),
(N'Purchase Team'),(N'Accounts Team')
) v(Name)
WHERE NOT EXISTS(SELECT 1 FROM dbo.RoleDefinition r WHERE r.Name=v.Name);

/* Backward-compatible role constraints for existing/custom role names. */
IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.AppUser') AND name=N'CK_AppUser_Role')
 ALTER TABLE dbo.AppUser DROP CONSTRAINT CK_AppUser_Role;
GO

DECLARE @RoleNames TABLE(Name NVARCHAR(80));
INSERT @RoleNames(Name) VALUES
(N'Owner'),(N'Admin'),(N'Accountant'),(N'Sales Team'),(N'Sales'),(N'Store Manager'),(N'Store'),
(N'Production Supervisor'),(N'Production'),(N'QC'),(N'Packing'),(N'Worker'),(N'Purchase Team'),(N'Accounts Team');

/* Module keys mirror existing Angular routes/menu items. */
DECLARE @Modules TABLE(ModuleKey NVARCHAR(80));
INSERT @Modules(ModuleKey) VALUES
(N'dashboard'),(N'company'),(N'raw-material-master'),(N'finished-product-master'),(N'suppliers'),(N'dealers-customers'),
(N'workers'),(N'chart-of-accounts'),(N'raw-material-stock'),(N'physical-verification'),(N'finished-goods'),(N'barcodes'),(N'barcode-management'),
(N'purchase-requisition'),(N'purchase'),(N'grn'),(N'purchase-invoice'),(N'purchase-return'),(N'supplier-payment'),
(N'bom'),(N'production'),(N'job-cards'),(N'material-issue'),(N'production-entry'),(N'quality-control'),(N'quality-checkpoint'),(N'rework'),
(N'packaging-configuration'),(N'packaging-bom'),(N'packing-entry'),(N'attendance'),(N'worker-payments'),
(N'sales-quotation'),(N'sales-order'),(N'sales-invoice'),(N'pos'),(N'dispatch'),(N'delivery-challan'),(N'receipt'),(N'sales-return'),
(N'dealer-price-list'),(N'payment-follow-up'),(N'dealer-portal'),(N'vouchers'),(N'ledger'),(N'trial-balance'),(N'cash-book'),(N'bank-book'),
(N'financial-statements'),(N'gst'),(N'gst-maintenance'),(N'expenses'),(N'reports'),(N'users-roles'),(N'notifications'),(N'backup-audit');

/* Every existing role starts with full access. Admin can tighten it later. */
INSERT dbo.RoleModulePermission(RoleId,ModuleKey,CanView,CanAdd,CanEdit,CanDelete,CanPrint,CanExport)
SELECT r.Id,m.ModuleKey,1,1,1,1,1,1
FROM dbo.RoleDefinition r CROSS JOIN @Modules m
WHERE r.IsDeleted=0
 AND NOT EXISTS(SELECT 1 FROM dbo.RoleModulePermission p WHERE p.RoleId=r.Id AND p.ModuleKey=m.ModuleKey);

/* Ready-made presets; existing roles are not changed automatically. */
DELETE FROM dbo.RolePreset;
INSERT dbo.RolePreset(PresetName,ModuleKey,CanView,CanAdd,CanEdit,CanDelete,CanPrint,CanExport)
SELECT v.PresetName,v.ModuleKey,v.CanView,v.CanAdd,v.CanEdit,v.CanDelete,v.CanPrint,v.CanExport
FROM (VALUES
(N'Admin',N'__ALL__',1,1,1,1,1,1),
(N'Sales Team',N'dashboard',1,0,0,0,0,0),
(N'Sales Team',N'dealers-customers',1,0,0,0,0,0),(N'Sales Team',N'finished-goods',1,0,0,0,0,0),
(N'Sales Team',N'sales-quotation',1,1,1,0,1,1),(N'Sales Team',N'sales-order',1,1,1,0,1,1),
(N'Sales Team',N'sales-invoice',1,1,1,0,1,1),(N'Sales Team',N'pos',1,1,1,0,1,1),
(N'Sales Team',N'dispatch',1,1,1,0,1,1),(N'Sales Team',N'delivery-challan',1,1,1,0,1,1),
(N'Sales Team',N'receipt',1,1,1,0,1,1),(N'Sales Team',N'sales-return',1,1,1,0,1,1),
(N'Sales Team',N'dealer-price-list',1,0,0,0,1,1),(N'Sales Team',N'dealer-portal',1,1,1,0,1,1),
(N'Sales Team',N'payment-follow-up',1,1,1,0,1,1),(N'Sales Team',N'barcodes',1,0,0,0,1,1),(N'Sales Team',N'reports',1,0,0,0,1,0),
(N'Accounts Team',N'dashboard',1,0,0,0,0,0),(N'Accounts Team',N'vouchers',1,1,1,0,1,1),
(N'Accounts Team',N'expenses',1,1,1,0,1,1),(N'Accounts Team',N'chart-of-accounts',1,1,1,0,1,1),
(N'Accounts Team',N'cash-book',1,0,0,0,1,1),(N'Accounts Team',N'bank-book',1,0,0,0,1,1),(N'Accounts Team',N'ledger',1,0,0,0,1,1),
(N'Accounts Team',N'gst',1,0,0,0,1,1),(N'Accounts Team',N'gst-maintenance',1,1,1,0,1,1),(N'Accounts Team',N'receipt',1,1,1,0,1,1),
(N'Accounts Team',N'supplier-payment',1,1,1,0,1,1),(N'Accounts Team',N'purchase-invoice',1,0,0,0,1,1),(N'Accounts Team',N'reports',1,0,0,0,1,1),
(N'Accounts Team',N'dealers-customers',1,0,0,0,0,0),(N'Accounts Team',N'suppliers',1,0,0,0,0,0),
(N'Store Manager',N'raw-material-stock',1,1,1,0,1,1),(N'Store Manager',N'physical-verification',1,1,1,0,1,1),
(N'Store Manager',N'finished-goods',1,1,1,0,1,1),(N'Store Manager',N'grn',1,1,1,0,1,1),
(N'Store Manager',N'material-issue',1,1,1,0,1,1),(N'Store Manager',N'barcodes',1,1,1,0,1,1),
(N'Store Manager',N'packing-entry',1,1,1,0,1,1),(N'Store Manager',N'raw-material-master',1,0,0,0,0,0),(N'Store Manager',N'finished-product-master',1,0,0,0,0,0),(N'Store Manager',N'purchase',1,0,0,0,0,0),
(N'Purchase Team',N'purchase-requisition',1,1,1,0,1,1),(N'Purchase Team',N'purchase',1,1,1,0,1,1),
(N'Purchase Team',N'grn',1,1,1,0,1,1),(N'Purchase Team',N'purchase-invoice',1,1,1,0,1,1),(N'Purchase Team',N'purchase-return',1,1,1,0,1,1),
(N'Purchase Team',N'suppliers',1,1,1,0,1,1),(N'Purchase Team',N'raw-material-master',1,0,0,0,0,0),(N'Purchase Team',N'finished-product-master',1,0,0,0,0,0),(N'Purchase Team',N'raw-material-stock',1,0,0,0,0,0),
(N'Production Supervisor',N'bom',1,0,0,0,1,1),(N'Production Supervisor',N'production',1,1,1,0,1,1),
(N'Production Supervisor',N'material-issue',1,1,1,0,1,1),(N'Production Supervisor',N'job-cards',1,1,1,0,1,1),
(N'Production Supervisor',N'production-entry',1,1,1,0,1,1),(N'Production Supervisor',N'quality-control',1,1,1,0,1,1),
(N'Production Supervisor',N'rework',1,1,1,0,1,1),(N'Production Supervisor',N'packaging-configuration',1,1,1,0,1,1),
(N'Production Supervisor',N'packaging-bom',1,1,1,0,1,1),(N'Production Supervisor',N'packing-entry',1,1,1,0,1,1),
(N'Production Supervisor',N'workers',1,0,0,0,0,0),(N'Production Supervisor',N'attendance',1,1,1,0,1,1),
(N'Worker',N'dashboard',1,0,0,0,0,0),(N'Worker',N'job-cards',1,0,0,0,0,0)
) v(PresetName,ModuleKey,CanView,CanAdd,CanEdit,CanDelete,CanPrint,CanExport);
GO
