CREATE OR ALTER PROCEDURE dbo.USP_AUDITLOG_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,
    @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1)
    FROM dbo.AuditLog
    WHERE @SearchValue IS NULL OR Module LIKE N'%'+@SearchValue+N'%'
      OR RecordReference LIKE N'%'+@SearchValue+N'%' OR Action LIKE N'%'+@SearchValue+N'%';
    SET @ResultJson=(SELECT Id AS id,UserId AS userId,Module AS module,RecordReference AS recordReference,
        Action AS action,Details AS details,OccurredAt AS occurredAt
        FROM dbo.AuditLog
        WHERE @SearchValue IS NULL OR Module LIKE N'%'+@SearchValue+N'%'
          OR RecordReference LIKE N'%'+@SearchValue+N'%' OR Action LIKE N'%'+@SearchValue+N'%'
        ORDER BY OccurredAt DESC,Id DESC
        OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');
    SET @Message=N'Audit log loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ERPBACKUP_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,
    @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.ERPBackup
    WHERE @SearchValue IS NULL OR BackupName LIKE N'%'+@SearchValue+N'%' OR BackupType LIKE N'%'+@SearchValue+N'%';
    SET @ResultJson=(SELECT Id AS id,BackupName AS backupName,BackupType AS backupType,RecordCount AS recordCount,
        ManifestJson AS manifestJson,CreatedAt AS createdAt
        FROM dbo.ERPBackup
        WHERE @SearchValue IS NULL OR BackupName LIKE N'%'+@SearchValue+N'%' OR BackupType LIKE N'%'+@SearchValue+N'%'
        ORDER BY CreatedAt DESC,Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');
    SET @Message=N'Backup history loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ERPBACKUP_CREATE
    @BackupName NVARCHAR(160),@BackupType NVARCHAR(20),@RecordCount BIGINT,@ManifestJson NVARCHAR(MAX),
    @UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF NULLIF(LTRIM(RTRIM(@BackupName)),N'') IS NULL THROW 50991,N'Backup name is required.',1;
        IF @BackupType NOT IN(N'Audit Export',N'Manifest') THROW 50992,N'Select a valid backup type.',1;
        IF ISJSON(@ManifestJson)<>1 THROW 50993,N'Manifest must contain valid JSON.',1;
        BEGIN TRANSACTION;
        INSERT dbo.ERPBackup(BackupName,BackupType,RecordCount,ManifestJson,CreatedBy)
        VALUES(LTRIM(RTRIM(@BackupName)),@BackupType,@RecordCount,@ManifestJson,@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'ERPBackup',CONVERT(NVARCHAR(120),@ReturnId),N'Create',
            (SELECT @BackupName AS backupName,@BackupType AS backupType,@RecordCount AS recordCount FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;SET @Message=N'Backup manifest recorded.';SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION;SET @ReturnId=NULL;SET @IsSucceeded=0;SET @Message=ERROR_MESSAGE();END CATCH
END;
GO
