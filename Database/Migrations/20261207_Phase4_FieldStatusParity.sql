/* Additive Phase 4 status parity */

IF EXISTS(SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID(N'dbo.CompanyBranch') AND name=N'CK_CompanyBranch_Status')
    ALTER TABLE dbo.CompanyBranch DROP CONSTRAINT CK_CompanyBranch_Status;
GO
ALTER TABLE dbo.CompanyBranch ADD CONSTRAINT CK_CompanyBranch_Status CHECK(Status IN(N'Active',N'Pending',N'Inactive'));
GO
