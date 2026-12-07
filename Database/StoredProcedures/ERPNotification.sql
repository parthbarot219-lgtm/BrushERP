CREATE OR ALTER PROCEDURE dbo.USP_ERPNOTIFICATION_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,
    @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.ERPNotification
    WHERE (@SearchValue IS NULL OR Category LIKE N'%'+@SearchValue+N'%' OR Title LIKE N'%'+@SearchValue+N'%' OR Message LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT Id AS id,Category AS category,Title AS title,Message AS message,Severity AS severity,Status AS status,
        ReferenceModule AS referenceModule,ReferenceId AS referenceId,CreatedAt AS createdAt,UpdatedAt AS updatedAt
        FROM dbo.ERPNotification
        WHERE (@SearchValue IS NULL OR Category LIKE N'%'+@SearchValue+N'%' OR Title LIKE N'%'+@SearchValue+N'%' OR Message LIKE N'%'+@SearchValue+N'%')
        ORDER BY CASE WHEN Status=N'Open' THEN 0 ELSE 1 END,CreatedAt DESC,Id DESC
        OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Notifications loaded.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ERPNOTIFICATION_INSERT
    @Category NVARCHAR(40),@Title NVARCHAR(160),@NotificationMessage NVARCHAR(500),@Severity NVARCHAR(12),
    @ReferenceModule NVARCHAR(40)=NULL,@ReferenceId BIGINT=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF NULLIF(LTRIM(RTRIM(@Category)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@Title)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@NotificationMessage)),N'') IS NULL THROW 50981,N'Category, title and message are required.',1;
        IF @Severity NOT IN(N'High',N'Medium',N'Low') THROW 50982,N'Select a valid severity.',1;
        INSERT dbo.ERPNotification(Category,Title,Message,Severity,ReferenceModule,ReferenceId,CreatedBy)
        VALUES(LTRIM(RTRIM(@Category)),LTRIM(RTRIM(@Title)),LTRIM(RTRIM(@NotificationMessage)),@Severity,NULLIF(LTRIM(RTRIM(@ReferenceModule)),N''),@ReferenceId,@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        SET @Message=N'Notification created.';SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH SET @ReturnId=NULL;SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_ERPNOTIFICATION_DONE
    @Id BIGINT,@UserId BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.ERPNotification SET Status=N'Done',UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        COMMIT TRANSACTION;SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Notification marked done.' ELSE N'Notification was not found.' END;
    END TRY
    BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION;SET @IsSucceeded=0;SET @Message=ERROR_MESSAGE();END CATCH
END;
GO
