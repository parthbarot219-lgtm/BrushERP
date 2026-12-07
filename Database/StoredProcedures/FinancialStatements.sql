CREATE OR ALTER PROCEDURE dbo.USP_FINANCIALSTATEMENT_REPORT
    @ReportType NVARCHAR(20),@FromDate DATE=NULL,@ToDate DATE=NULL,
    @SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
    @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,
    @Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END;
    SET @PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
    SET @ToDate=COALESCE(@ToDate,CONVERT(DATE,GETUTCDATE()));
    SET @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
    BEGIN TRY
        IF @ReportType NOT IN(N'ProfitLoss',N'BalanceSheet',N'CashFlow') THROW 50995,N'Select a valid financial statement.',1;
        IF @ReportType=N'ProfitLoss' AND (@FromDate IS NULL OR @ToDate IS NULL) THROW 50996,N'P&L requires from and to dates.',1;

        IF @ReportType=N'ProfitLoss'
        BEGIN
            CREATE TABLE #StatementLine(Code NVARCHAR(30),Name NVARCHAR(160),AccountGroup NVARCHAR(20),Amount DECIMAL(18,2));
            INSERT #StatementLine
            SELECT a.Code,a.Name,a.AccountGroup,
                CASE WHEN a.AccountGroup=N'Income' THEN
                    COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND v.VoucherDate>=@FromDate AND v.VoucherDate<=@ToDate),0)
                    -COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND v.VoucherDate>=@FromDate AND v.VoucherDate<=@ToDate),0)
                ELSE
                    COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND v.VoucherDate>=@FromDate AND v.VoucherDate<=@ToDate),0)
                    -COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND v.VoucherDate>=@FromDate AND v.VoucherDate<=@ToDate),0)
                END
            FROM dbo.ChartOfAccount a
            WHERE a.IsDeleted=0 AND a.AccountGroup IN(N'Income',N'Expenses')
              AND (@SearchValue IS NULL OR a.Code LIKE N'%'+@SearchValue+N'%' OR a.Name LIKE N'%'+@SearchValue+N'%');

            DECLARE @Income DECIMAL(18,2),@Expenses DECIMAL(18,2);
            SELECT @Income=COALESCE(SUM(CASE WHEN AccountGroup=N'Income' THEN Amount ELSE 0 END),0),
                   @Expenses=COALESCE(SUM(CASE WHEN AccountGroup=N'Expenses' THEN Amount ELSE 0 END),0)
            FROM #StatementLine;
            SET @TotalRecord=(SELECT COUNT_BIG(1) FROM #StatementLine);
            SET @ResultJson=(SELECT @ReportType AS reportType,@FromDate AS fromDate,@ToDate AS toDate,
                JSON_QUERY((SELECT Code AS code,Name AS name,AccountGroup AS accountGroup,Amount AS amount
                    FROM #StatementLine ORDER BY AccountGroup DESC,Code OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH)) AS lines,
                JSON_QUERY((SELECT @Income AS income,@Expenses AS expenses,@Income-@Expenses AS netProfit FOR JSON PATH,WITHOUT_ARRAY_WRAPPER)) AS totals
                FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
        END
        ELSE IF @ReportType=N'BalanceSheet'
        BEGIN
            CREATE TABLE #BalanceLine(Id BIGINT,Code NVARCHAR(30),Name NVARCHAR(160),AccountGroup NVARCHAR(20),Amount DECIMAL(18,2));
            INSERT #BalanceLine
            SELECT a.Id,a.Code,a.Name,a.AccountGroup,
                CASE WHEN a.AccountGroup IN(N'Assets',N'Expenses') THEN
                    a.OpeningBalance
                    +COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                    -COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                ELSE
                    a.OpeningBalance
                    +COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                    -COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                END
            FROM dbo.ChartOfAccount a
            WHERE a.IsDeleted=0
              AND (@SearchValue IS NULL OR a.Code LIKE N'%'+@SearchValue+N'%' OR a.Name LIKE N'%'+@SearchValue+N'%');

            DECLARE @Assets DECIMAL(18,2),@Liabilities DECIMAL(18,2),@Capital DECIMAL(18,2),@NetIncome DECIMAL(18,2);
            SELECT @Assets=COALESCE(SUM(CASE WHEN AccountGroup=N'Assets' THEN Amount ELSE 0 END),0),
                   @Liabilities=COALESCE(SUM(CASE WHEN AccountGroup=N'Liabilities' THEN Amount ELSE 0 END),0),
                   @Capital=COALESCE(SUM(CASE WHEN AccountGroup=N'Capital' THEN Amount ELSE 0 END),0)
            FROM #BalanceLine;
            CREATE TABLE #NetLine(Amount DECIMAL(18,2));
            INSERT #NetLine
            SELECT CASE WHEN a.AccountGroup=N'Income' THEN
                    COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                    -COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                ELSE
                    COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.CreditAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                    -COALESCE((SELECT SUM(v.Amount) FROM dbo.AccountingVoucher v WHERE v.DebitAccountId=a.Id AND v.VoucherDate<=@ToDate),0)
                END
            FROM dbo.ChartOfAccount a
            WHERE a.IsDeleted=0 AND a.AccountGroup IN(N'Income',N'Expenses');
            SELECT @NetIncome=COALESCE(SUM(Amount),0) FROM #NetLine;

            SET @TotalRecord=(SELECT COUNT_BIG(1) FROM #BalanceLine);
            SET @ResultJson=(SELECT @ReportType AS reportType,@ToDate AS asOfDate,
                JSON_QUERY((SELECT Code AS code,Name AS name,AccountGroup AS accountGroup,Amount AS amount
                    FROM #BalanceLine WHERE Amount<>0 ORDER BY AccountGroup,Code OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH)) AS lines,
                JSON_QUERY((SELECT @Assets AS assets,@Liabilities AS liabilities,@Capital AS capital,@NetIncome AS retainedEarnings,
                    @Liabilities+@Capital+@NetIncome AS liabilitiesAndCapital,@Assets-(@Liabilities+@Capital+@NetIncome) AS difference
                    FOR JSON PATH,WITHOUT_ARRAY_WRAPPER)) AS totals
                FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
        END
        ELSE
        BEGIN
            CREATE TABLE #CashLine(Category NVARCHAR(20),Amount DECIMAL(18,2));
            INSERT #CashLine
            SELECT CASE WHEN c.AccountGroup IN(N'Income',N'Expenses',N'Assets',N'Liabilities') THEN N'Operating'
                        WHEN c.AccountGroup=N'Capital' THEN N'Financing' ELSE N'Operating' END,
                   SUM(CASE WHEN v.DebitAccountId=cash.Id THEN v.Amount ELSE -v.Amount END)
            FROM dbo.AccountingVoucher v
            JOIN dbo.ChartOfAccount cash ON cash.Id IN(v.DebitAccountId,v.CreditAccountId)
            JOIN dbo.ChartOfAccount c ON c.Id=CASE WHEN v.DebitAccountId=cash.Id THEN v.CreditAccountId ELSE v.DebitAccountId END
            WHERE cash.AccountGroup=N'Assets' AND (cash.Name LIKE N'%Cash%' OR cash.Name LIKE N'%Bank%' OR cash.Subgroup LIKE N'%Cash%' OR cash.Subgroup LIKE N'%Bank%')
              AND (@FromDate IS NULL OR v.VoucherDate>=@FromDate) AND v.VoucherDate<=@ToDate
            GROUP BY CASE WHEN c.AccountGroup IN(N'Income',N'Expenses',N'Assets',N'Liabilities') THEN N'Operating'
                          WHEN c.AccountGroup=N'Capital' THEN N'Financing' ELSE N'Operating' END;
            DECLARE @Operating DECIMAL(18,2),@Financing DECIMAL(18,2);
            SELECT @Operating=COALESCE(SUM(CASE WHEN Category=N'Operating' THEN Amount ELSE 0 END),0),
                   @Financing=COALESCE(SUM(CASE WHEN Category=N'Financing' THEN Amount ELSE 0 END),0)
            FROM #CashLine;
            SET @TotalRecord=(SELECT COUNT_BIG(1) FROM #CashLine);
            SET @ResultJson=(SELECT @ReportType AS reportType,@FromDate AS fromDate,@ToDate AS toDate,
                JSON_QUERY((SELECT Category AS category,Amount AS amount FROM #CashLine ORDER BY Category FOR JSON PATH)) AS lines,
                JSON_QUERY((SELECT @Operating AS operatingActivity,CONVERT(DECIMAL(18,2),0) AS investingActivity,@Financing AS financingActivity,
                    @Operating+@Financing AS netCashFlow FOR JSON PATH,WITHOUT_ARRAY_WRAPPER)) AS totals
                FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
        END;
        SET @ResultJson=COALESCE(@ResultJson,N'{}');
        SET @Message=CASE @ReportType WHEN N'ProfitLoss' THEN N'P&L calculated from posted vouchers.'
                                     WHEN N'BalanceSheet' THEN N'Balance sheet calculated from opening balances and posted vouchers.'
                                     ELSE N'Cash flow calculated from cash/bank voucher movement.' END;
        SET @IsSucceeded=1;
    END TRY
    BEGIN CATCH
        SET @TotalRecord=0;SET @ResultJson=N'{}';SET @Message=ERROR_MESSAGE();SET @IsSucceeded=0;
    END CATCH
END;
GO
