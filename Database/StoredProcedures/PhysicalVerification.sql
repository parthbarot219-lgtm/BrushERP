CREATE OR ALTER PROCEDURE dbo.USP_PHYSICALVERIFICATION_LIST
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END; SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.PhysicalVerification v JOIN dbo.RawMaterial r ON r.Id=v.MaterialId
    WHERE v.IsDeleted=0 AND (@SearchValue IS NULL OR r.Name LIKE N'%'+@SearchValue+N'%' OR r.Code LIKE N'%'+@SearchValue+N'%');
    SET @ResultJson=(SELECT v.Id AS id,v.VerificationDate AS verificationDate,v.MaterialId AS materialId,r.Code AS materialCode,r.Name AS materialName,r.Unit AS unit,
        v.CountedQuantity AS countedQuantity,v.BookQuantity AS bookQuantity,v.Difference AS difference,v.Remarks AS remarks,v.IsPosted AS isPosted,v.PostMovementId AS postMovementId
    FROM dbo.PhysicalVerification v JOIN dbo.RawMaterial r ON r.Id=v.MaterialId WHERE v.IsDeleted=0
        AND (@SearchValue IS NULL OR r.Name LIKE N'%'+@SearchValue+N'%' OR r.Code LIKE N'%'+@SearchValue+N'%')
    ORDER BY v.VerificationDate DESC,v.Id DESC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'Physical verifications loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PHYSICALVERIFICATION_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT v.Id AS id,v.VerificationDate AS verificationDate,v.MaterialId AS materialId,r.Code AS materialCode,r.Name AS materialName,r.Unit AS unit,
        v.CountedQuantity AS countedQuantity,v.BookQuantity AS bookQuantity,v.Difference AS difference,v.Remarks AS remarks,v.IsPosted AS isPosted,v.PostMovementId AS postMovementId
    FROM dbo.PhysicalVerification v JOIN dbo.RawMaterial r ON r.Id=v.MaterialId WHERE v.Id=@Id AND v.IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Physical verification loaded.' ELSE N'Physical verification was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PHYSICALVERIFICATION_INSERT
    @VerificationDate DATE,@MaterialId BIGINT,@CountedQuantity DECIMAL(18,3),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @CountedQuantity<0 THROW 50101,N'Counted quantity cannot be negative.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE Id=@MaterialId AND IsDeleted=0) THROW 50102,N'Raw material was not found.',1;
        INSERT dbo.PhysicalVerification(VerificationDate,MaterialId,CountedQuantity,Remarks,CreatedBy)
        VALUES(@VerificationDate,@MaterialId,@CountedQuantity,NULLIF(@Remarks,N''),@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PhysicalVerification',CONVERT(NVARCHAR(120),@ReturnId),N'Create',N'{"posted":false}');
        COMMIT TRANSACTION;
        SET @Message=N'Physical verification saved as a draft.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PHYSICALVERIFICATION_UPDATE
    @Id BIGINT,@VerificationDate DATE,@MaterialId BIGINT,@CountedQuantity DECIMAL(18,3),@Remarks NVARCHAR(500)=NULL,@UserId BIGINT=NULL,
    @ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @CountedQuantity<0 THROW 50103,N'Counted quantity cannot be negative.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.RawMaterial WHERE Id=@MaterialId AND IsDeleted=0) THROW 50109,N'Raw material was not found.',1;
        UPDATE dbo.PhysicalVerification SET VerificationDate=@VerificationDate,MaterialId=@MaterialId,CountedQuantity=@CountedQuantity,
            Remarks=NULLIF(@Remarks,N''),UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0 AND IsPosted=0;
        IF @@ROWCOUNT=0 THROW 50104,N'Only an existing draft verification can be changed.',1;
        SET @ReturnId=@Id;
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PhysicalVerification',CONVERT(NVARCHAR(120),@Id),N'Update',N'{"posted":false}');
        COMMIT TRANSACTION;
        SET @Message=N'Physical verification draft updated.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PHYSICALVERIFICATION_DELETE
    @Id BIGINT,@UserId BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.PhysicalVerification SET IsDeleted=1,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0 AND IsPosted=0;
        IF @@ROWCOUNT=0 THROW 50105,N'Only an existing draft verification can be deleted.',1;
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@UserId,N'PhysicalVerification',CONVERT(NVARCHAR(120),@Id),N'Delete',N'{"posted":false}');
        COMMIT TRANSACTION; SET @Message=N'Physical verification draft deleted.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_PHYSICALVERIFICATION_POST
    @Id BIGINT,@UserId BIGINT=NULL,@ReturnMovementId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @MaterialId BIGINT,@Counted DECIMAL(18,3),@VerificationDate DATE,@Remarks NVARCHAR(500),@IsPosted BIT,
        @OpeningStock DECIMAL(18,3),@StorageLocation NVARCHAR(120),@BookQuantity DECIMAL(18,3),@Difference DECIMAL(18,3),@MovementType NVARCHAR(30);
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @MaterialId=MaterialId,@Counted=CountedQuantity,@VerificationDate=VerificationDate,@Remarks=Remarks,@IsPosted=IsPosted
        FROM dbo.PhysicalVerification WITH(UPDLOCK,HOLDLOCK) WHERE Id=@Id AND IsDeleted=0;
        IF @MaterialId IS NULL THROW 50106,N'Physical verification was not found.',1;
        IF @IsPosted=1 THROW 50107,N'Physical verification has already been posted.',1;
        SET @ReturnMovementId=NULL;
        SELECT @OpeningStock=OpeningStock,@StorageLocation=StorageLocation FROM dbo.RawMaterial WITH(UPDLOCK,HOLDLOCK) WHERE Id=@MaterialId AND IsDeleted=0;
        SELECT @BookQuantity=@OpeningStock+COALESCE(SUM(CASE MovementType
            WHEN N'Opening' THEN Quantity WHEN N'Purchase Inward' THEN Quantity WHEN N'Return from Production' THEN Quantity WHEN N'Adjust +' THEN Quantity
            WHEN N'Issue to Production' THEN -Quantity WHEN N'Adjust -' THEN -Quantity WHEN N'Damaged' THEN -Quantity WHEN N'Return to Supplier' THEN -Quantity ELSE 0 END),0)
        FROM dbo.RawMaterialMovement WITH(UPDLOCK,HOLDLOCK) WHERE MaterialId=@MaterialId;
        SET @Difference=@Counted-@BookQuantity;
        IF @Difference<>0
        BEGIN
            SET @MovementType=CASE WHEN @Difference>0 THEN N'Adjust +' ELSE N'Adjust -' END;
            IF @Difference<0 AND ABS(@Difference)>@BookQuantity THROW 50108,N'Adjustment would make raw-material stock negative.',1;
            INSERT dbo.RawMaterialMovement(MaterialId,MovementDate,MovementType,Quantity,Rate,Reference,FromLocation,ToLocation,Remarks,CreatedBy)
            VALUES(@MaterialId,@VerificationDate,@MovementType,ABS(@Difference),0,N'Physical verification PV-'+CONVERT(NVARCHAR(30),@Id),
                CASE WHEN @MovementType=N'Adjust -' THEN @StorageLocation END,CASE WHEN @MovementType=N'Adjust +' THEN @StorageLocation END,N'Physical verification adjustment',@UserId);
            SET @ReturnMovementId=CONVERT(BIGINT,SCOPE_IDENTITY());
            INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@UserId,N'RawMaterialStock',CONVERT(NVARCHAR(120),@ReturnMovementId),N'PostMovement',
                (SELECT @MaterialId AS materialId,@MovementType AS movementType,ABS(@Difference) AS quantity,@Id AS verificationId FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        END
        UPDATE dbo.PhysicalVerification SET BookQuantity=@BookQuantity,Difference=@Difference,IsPosted=1,PostMovementId=@ReturnMovementId,
            UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id;
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'PhysicalVerification',CONVERT(NVARCHAR(120),@Id),N'Post',
            (SELECT @BookQuantity AS bookQuantity,@Counted AS countedQuantity,@Difference AS difference FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION; SET @Message=N'Physical verification posted.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @ReturnMovementId=NULL; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
