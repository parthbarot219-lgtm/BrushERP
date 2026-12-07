CREATE OR ALTER PROCEDURE dbo.USP_DEALERPRICELIST_LIST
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
    FROM dbo.DealerPriceList d
    JOIN dbo.DealerCustomer c ON c.Id=d.CustomerId
    JOIN dbo.FinishedProduct p ON p.Id=d.ProductId
    WHERE d.IsDeleted=0
      AND (@SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR c.Code LIKE N'%'+@SearchValue+N'%'
        OR p.Name LIKE N'%'+@SearchValue+N'%' OR p.Code LIKE N'%'+@SearchValue+N'%');

    SET @ResultJson=(SELECT d.Id AS id,d.CustomerId AS customerId,c.Code AS customerCode,c.BusinessName AS customerName,
        d.ProductId AS productId,p.Code AS productCode,p.Name AS productName,d.Rate AS rate,
        d.DiscountPercent AS discountPercent,d.ValidFrom AS validFrom,d.ValidUntil AS validUntil,
        d.Remarks AS remarks,d.Status AS status,d.CreatedAt AS createdAt
        FROM dbo.DealerPriceList d
        JOIN dbo.DealerCustomer c ON c.Id=d.CustomerId
        JOIN dbo.FinishedProduct p ON p.Id=d.ProductId
        WHERE d.IsDeleted=0
          AND (@SearchValue IS NULL OR c.BusinessName LIKE N'%'+@SearchValue+N'%' OR c.Code LIKE N'%'+@SearchValue+N'%'
            OR p.Name LIKE N'%'+@SearchValue+N'%' OR p.Code LIKE N'%'+@SearchValue+N'%')
        ORDER BY d.ValidFrom DESC,d.Id DESC
        OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]');
    SET @Message=N'Dealer price list loaded.';
    SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_DEALERPRICELIST_INSERT
    @CustomerId BIGINT,@ProductId BIGINT,@Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),
    @ValidFrom DATE,@ValidUntil DATE,@Remarks NVARCHAR(500)=NULL,@Status NVARCHAR(12)=N'Active',
    @UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF @Rate<0 THROW 50901,N'Dealer rate cannot be negative.',1;
        IF @DiscountPercent<0 OR @DiscountPercent>100 THROW 50902,N'Discount percent must be between 0 and 100.',1;
        IF @ValidUntil<@ValidFrom THROW 50903,N'Validity end cannot be before validity start.',1;
        IF @Status NOT IN(N'Active',N'Inactive') THROW 50904,N'Select a valid status.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer WHERE Id=@CustomerId AND IsDeleted=0) THROW 50905,N'Dealer/customer was not found.',1;
        IF NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0) THROW 50906,N'Finished product was not found.',1;
        BEGIN TRANSACTION;
        INSERT dbo.DealerPriceList(CustomerId,ProductId,Rate,DiscountPercent,ValidFrom,ValidUntil,Remarks,Status,CreatedBy)
        VALUES(@CustomerId,@ProductId,@Rate,@DiscountPercent,@ValidFrom,@ValidUntil,NULLIF(LTRIM(RTRIM(@Remarks)),N''),@Status,@UserId);
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
        VALUES(@UserId,N'DealerPriceList',CONVERT(NVARCHAR(120),@ReturnId),N'Create',
            (SELECT @CustomerId AS customerId,@ProductId AS productId,@Rate AS rate,@DiscountPercent AS discountPercent,@ValidFrom AS validFrom,@ValidUntil AS validUntil FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;SET @Message=N'Dealer price added.';SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'An identical dealer price date range already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_DEALERPRICELIST_UPDATE
    @Id BIGINT,@Rate DECIMAL(18,4),@DiscountPercent DECIMAL(7,3),
    @ValidFrom DATE,@ValidUntil DATE,@Remarks NVARCHAR(500)=NULL,@Status NVARCHAR(12)=N'Active',
    @UserId BIGINT=NULL,@ReturnId BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;SET XACT_ABORT ON;
    BEGIN TRY
        IF @Rate<0 THROW 50911,N'Dealer rate cannot be negative.',1;
        IF @DiscountPercent<0 OR @DiscountPercent>100 THROW 50912,N'Discount percent must be between 0 and 100.',1;
        IF @ValidUntil<@ValidFrom THROW 50913,N'Validity end cannot be before validity start.',1;
        IF @Status NOT IN(N'Active',N'Inactive') THROW 50914,N'Select a valid status.',1;
        BEGIN TRANSACTION;
        UPDATE dbo.DealerPriceList
        SET Rate=@Rate,DiscountPercent=@DiscountPercent,ValidFrom=@ValidFrom,ValidUntil=@ValidUntil,
            Remarks=NULLIF(LTRIM(RTRIM(@Remarks)),N''),Status=@Status,UpdatedBy=@UserId,UpdatedAt=SYSUTCDATETIME()
        WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1
            INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details)
            VALUES(@UserId,N'DealerPriceList',CONVERT(NVARCHAR(120),@Id),N'Update',
                (SELECT @Rate AS rate,@DiscountPercent AS discountPercent,@ValidFrom AS validFrom,@ValidUntil AS validUntil,@Status AS status FOR JSON PATH,WITHOUT_ARRAY_WRAPPER));
        COMMIT TRANSACTION;
        SET @Message=CASE WHEN @IsSucceeded=1 THEN N'Dealer price updated.' ELSE N'Dealer price was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL;SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'An identical dealer price date range already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO
