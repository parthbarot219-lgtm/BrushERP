$ErrorActionPreference = 'Stop'

$entities = @(
    @{ Prefix='COMPANYBRANCH'; Table='dbo.CompanyBranch'; Module='CompanyBranch'; Search='Name'; Code=$false; Fields=@(
        @{N='ParentId';J='parentId';T='BIGINT'},@{N='Name';J='name';T='NVARCHAR(160)'},@{N='Type';J='type';T='NVARCHAR(20)'},@{N='City';J='city';T='NVARCHAR(80)'},@{N='State';J='state';T='NVARCHAR(80)'},@{N='Gstin';J='gstin';T='NVARCHAR(20)'},@{N='Address';J='address';T='NVARCHAR(300)'},@{N='Phone';J='phone';T='NVARCHAR(25)'},@{N='Email';J='email';T='NVARCHAR(254)'},@{N='Status';J='status';T='NVARCHAR(12)'}
    ) },
    @{ Prefix='FINISHEDPRODUCT'; Table='dbo.FinishedProduct'; Module='FinishedProduct'; Search='Name'; Code=$true; Fields=@(
        @{N='Code';J='code';T='NVARCHAR(50)'},@{N='Name';J='name';T='NVARCHAR(160)'},@{N='Category';J='category';T='NVARCHAR(50)'},@{N='Brand';J='brand';T='NVARCHAR(100)'},@{N='Size';J='size';T='NVARCHAR(50)'},@{N='Variant';J='variant';T='NVARCHAR(100)'},@{N='Unit';J='unit';T='NVARCHAR(20)'},@{N='Barcode';J='barcode';T='NVARCHAR(80)'},@{N='Hsn';J='hsn';T='NVARCHAR(20)'},@{N='GstPercent';J='gstPercent';T='DECIMAL(5,2)'},@{N='StandardPrice';J='standardPrice';T='DECIMAL(18,2)'},@{N='DealerPrice';J='dealerPrice';T='DECIMAL(18,2)'},@{N='DistributorPrice';J='distributorPrice';T='DECIMAL(18,2)'},@{N='RetailPrice';J='retailPrice';T='DECIMAL(18,2)'},@{N='MinimumStock';J='minimumStock';T='DECIMAL(18,3)'},@{N='OpeningStock';J='openingStock';T='DECIMAL(18,3)'},@{N='PackConfiguration';J='packConfiguration';T='NVARCHAR(120)'},@{N='ImageUrl';J='imageUrl';T='NVARCHAR(500)'},@{N='Status';J='status';T='NVARCHAR(12)'}
    ) },
    @{ Prefix='SUPPLIER'; Table='dbo.Supplier'; Module='Supplier'; Search='Name'; Code=$false; Fields=@(
        @{N='Name';J='name';T='NVARCHAR(160)'},@{N='ContactPerson';J='contactPerson';T='NVARCHAR(120)'},@{N='Phone';J='phone';T='NVARCHAR(25)'},@{N='Email';J='email';T='NVARCHAR(254)'},@{N='Gstin';J='gstin';T='NVARCHAR(20)'},@{N='Address';J='address';T='NVARCHAR(300)'},@{N='City';J='city';T='NVARCHAR(80)'},@{N='State';J='state';T='NVARCHAR(80)'},@{N='PaymentTerms';J='paymentTerms';T='NVARCHAR(20)'},@{N='OpeningBalance';J='openingBalance';T='DECIMAL(18,2)'},@{N='Status';J='status';T='NVARCHAR(12)'}
    ) },
    @{ Prefix='DEALERCUSTOMER'; Table='dbo.DealerCustomer'; Module='DealerCustomer'; Search='BusinessName'; Code=$true; Fields=@(
        @{N='Code';J='code';T='NVARCHAR(50)'},@{N='BusinessName';J='businessName';T='NVARCHAR(160)'},@{N='ContactPerson';J='contactPerson';T='NVARCHAR(120)'},@{N='Mobile';J='mobile';T='NVARCHAR(25)'},@{N='Whatsapp';J='whatsapp';T='NVARCHAR(25)'},@{N='Email';J='email';T='NVARCHAR(254)'},@{N='Gstin';J='gstin';T='NVARCHAR(20)'},@{N='State';J='state';T='NVARCHAR(80)'},@{N='City';J='city';T='NVARCHAR(80)'},@{N='Address';J='address';T='NVARCHAR(300)'},@{N='CreditLimit';J='creditLimit';T='DECIMAL(18,2)'},@{N='PaymentTerms';J='paymentTerms';T='NVARCHAR(25)'},@{N='Category';J='category';T='NVARCHAR(24)'},@{N='OpeningBalance';J='openingBalance';T='DECIMAL(18,2)'},@{N='Status';J='status';T='NVARCHAR(12)'}
    ) },
    @{ Prefix='WORKER'; Table='dbo.Worker'; Module='Worker'; Search='Name'; Code=$false; Fields=@(
        @{N='Name';J='name';T='NVARCHAR(160)'},@{N='Phone';J='phone';T='NVARCHAR(25)'},@{N='Address';J='address';T='NVARCHAR(300)'},@{N='JoiningDate';J='joiningDate';T='DATE'},@{N='PayType';J='payType';T='NVARCHAR(20)'},@{N='MonthlySalary';J='monthlySalary';T='DECIMAL(18,2)'},@{N='PieceRate';J='pieceRate';T='DECIMAL(18,4)'},@{N='Status';J='status';T='NVARCHAR(12)'}
    ) },
    @{ Prefix='CHARTOFACCOUNT'; Table='dbo.ChartOfAccount'; Module='ChartOfAccount'; Search='Name'; Code=$true; Fields=@(
        @{N='Code';J='code';T='NVARCHAR(30)'},@{N='Name';J='name';T='NVARCHAR(160)'},@{N='AccountGroup';J='accountGroup';T='NVARCHAR(20)'},@{N='Subgroup';J='subgroup';T='NVARCHAR(100)'},@{N='OpeningBalance';J='openingBalance';T='DECIMAL(18,2)'},@{N='IsSystem';J='isSystem';T='BIT'},@{N='Status';J='status';T='NVARCHAR(12)'}
    ) }
)

$out = [System.Collections.Generic.List[string]]::new()
foreach ($e in $entities) {
    $table = $e.Table
    $fields = $e.Fields
    $insertNames = ($fields | ForEach-Object { '[' + $_.N + ']' }) -join ','
    $insertSelect = ($fields | ForEach-Object { 'j.[' + $_.N + ']' }) -join ','
    $jsonColumns = ($fields | ForEach-Object { '[' + $_.N + '] ' + $_.T + ' ''$.' + $_.J + '''' }) -join ",`n            "
    $updates = ($fields | ForEach-Object { '[' + $_.N + ']=j.[' + $_.N + ']' }) -join ",`n            "
    $jsonSelect = @('Id AS id') + @($fields | ForEach-Object { '[' + $_.N + '] AS ' + $_.J }) + @('CreatedAt AS createdAt','UpdatedAt AS updatedAt')
    $jsonColumnsSelect = $jsonSelect -join ', '
    $search = '[' + $e.Search + ']'
    $sortSearchName = $e.Search
    $sortCode = if ($e.Code) { "`n        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'ASC' THEN [Code] END ASC,`n        CASE WHEN @SortColumn = N'Code' AND @SortDirection = N'DESC' THEN [Code] END DESC," } else { '' }
    $out.Add(@"
CREATE OR ALTER PROCEDURE dbo.USP_$($e.Prefix)_LIST
    @SearchValue NVARCHAR(160)=NULL,@SortColumn NVARCHAR(30)=N'$sortSearchName',@SortDirection NVARCHAR(4)=N'ASC',
    @PageSize INT=10,@PageNo INT=1,@ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 10 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @SortColumn=CASE WHEN @SortColumn IN(N'Id',N'$sortSearchName'$(if($e.Code){",N'Code'"})) THEN @SortColumn ELSE N'$sortSearchName' END;
    SET @SortDirection=CASE WHEN UPPER(@SortDirection)=N'DESC' THEN N'DESC' ELSE N'ASC' END;
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    SELECT @TotalRecord=COUNT_BIG(1) FROM $table WHERE IsDeleted=0 AND (@SearchValue IS NULL OR $search LIKE N'%' + @SearchValue + N'%');
    SET @ResultJson=(SELECT $jsonColumnsSelect FROM $table
        WHERE IsDeleted=0 AND (@SearchValue IS NULL OR $search LIKE N'%' + @SearchValue + N'%')
        ORDER BY
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'ASC' THEN Id END ASC,
            CASE WHEN @SortColumn=N'Id' AND @SortDirection=N'DESC' THEN Id END DESC,
            CASE WHEN @SortColumn=N'$sortSearchName' AND @SortDirection=N'ASC' THEN $search END ASC,
            CASE WHEN @SortColumn=N'$sortSearchName' AND @SortDirection=N'DESC' THEN $search END DESC,$sortCode
            Id ASC OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
    SET @ResultJson=COALESCE(@ResultJson,N'[]'); SET @Message=N'$($e.Module) records loaded.'; SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_$($e.Prefix)_GETBYID
    @Id BIGINT,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @ResultJson=(SELECT $jsonColumnsSelect FROM $table WHERE Id=@Id AND IsDeleted=0 FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @IsSucceeded=CASE WHEN @ResultJson IS NULL THEN 0 ELSE 1 END;
    SET @Message=CASE WHEN @IsSucceeded=1 THEN N'$($e.Module) record loaded.' ELSE N'$($e.Module) record was not found.' END;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_$($e.Prefix)_INSERT
    @PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@Id BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        INSERT $table($insertNames,CreatedBy) SELECT $insertSelect,@ActorId FROM OPENJSON(@PayloadJson) WITH($jsonColumns) AS j;
        SET @ReturnId=CONVERT(BIGINT,SCOPE_IDENTITY());
        INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'$($e.Module)',CONVERT(NVARCHAR(120),@ReturnId),N'Create',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=N'$($e.Module) record created.'; SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_$($e.Prefix)_UPDATE
    @Id BIGINT,@PayloadJson NVARCHAR(MAX),@ActorId BIGINT=NULL,@ReturnId BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF ISJSON(@PayloadJson)<>1 THROW 50001,N'Payload must be valid JSON.',1;
        BEGIN TRANSACTION;
        UPDATE t SET $updates,UpdatedBy=@ActorId,UpdatedAt=SYSUTCDATETIME()
        FROM $table AS t CROSS APPLY OPENJSON(@PayloadJson) WITH($jsonColumns) AS j
        WHERE t.Id=@Id AND t.IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END; SET @ReturnId=CASE WHEN @IsSucceeded=1 THEN @Id ELSE NULL END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@ActorId,N'$($e.Module)',CONVERT(NVARCHAR(120),@Id),N'Update',@PayloadJson);
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'$($e.Module) record updated.' ELSE N'$($e.Module) record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        SET @ReturnId=NULL; SET @IsSucceeded=0;
        SET @Message=CASE WHEN ERROR_NUMBER() IN(2601,2627) THEN N'A record with a duplicate unique value already exists.' ELSE ERROR_MESSAGE() END;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_$($e.Prefix)_DELETE
    @Id BIGINT,@DeletedBy BIGINT=NULL,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE $table SET IsDeleted=1,UpdatedBy=@DeletedBy,UpdatedAt=SYSUTCDATETIME() WHERE Id=@Id AND IsDeleted=0;
        SET @IsSucceeded=CASE WHEN @@ROWCOUNT=1 THEN 1 ELSE 0 END;
        IF @IsSucceeded=1 INSERT dbo.AuditLog(UserId,Module,RecordReference,Action,Details) VALUES(@DeletedBy,N'$($e.Module)',CONVERT(NVARCHAR(120),@Id),N'Archive',N'{"source":"USP_$($e.Prefix)_DELETE"}');
        COMMIT TRANSACTION; SET @Message=CASE WHEN @IsSucceeded=1 THEN N'$($e.Module) record archived.' ELSE N'$($e.Module) record was not found.' END;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION; SET @IsSucceeded=0; SET @Message=ERROR_MESSAGE();
    END CATCH
END;
GO
"@)
}

$targetFolder = Join-Path $PSScriptRoot '..\StoredProcedures'
for ($i = 0; $i -lt $entities.Count; $i++) {
    $target = Join-Path $targetFolder ($entities[$i].Module + '.sql')
    $out[$i] | Set-Content -LiteralPath $target -Encoding utf8
}
Write-Output "Wrote $($entities.Count * 5) SQL Server stored procedures in $($entities.Count) entity scripts."
