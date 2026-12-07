IF OBJECT_ID(N'dbo.PackingEntry',N'U') IS NULL
BEGIN
 CREATE TABLE dbo.PackingEntry
 (
  Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_PackingEntry PRIMARY KEY,
  EntryDate DATE NOT NULL,ConfigurationId BIGINT NOT NULL,PiecesPacked DECIMAL(18,3) NOT NULL,
  BoxesPacked DECIMAL(18,3) NOT NULL,CartonsPacked DECIMAL(18,3) NOT NULL,WorkerId BIGINT NULL,
  Remarks NVARCHAR(500) NULL,CreatedBy BIGINT NULL,CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_PackingEntry_CreatedAt DEFAULT(SYSUTCDATETIME()),
  CONSTRAINT FK_PackingEntry_Configuration FOREIGN KEY(ConfigurationId) REFERENCES dbo.PackagingConfiguration(Id),
  CONSTRAINT FK_PackingEntry_Worker FOREIGN KEY(WorkerId) REFERENCES dbo.Worker(Id),
  CONSTRAINT CK_PackingEntry_Quantities CHECK(PiecesPacked>0 AND ROUND(PiecesPacked,0)=PiecesPacked AND BoxesPacked>0 AND ROUND(BoxesPacked,0)=BoxesPacked AND CartonsPacked>0 AND ROUND(CartonsPacked,0)=CartonsPacked)
 );
 CREATE INDEX IX_PackingEntry_Date ON dbo.PackingEntry(EntryDate DESC,Id DESC);
 CREATE INDEX IX_PackingEntry_Configuration ON dbo.PackingEntry(ConfigurationId,EntryDate DESC);
END;
GO
