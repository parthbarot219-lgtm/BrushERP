/* BrushERP Phase 2 additive business-rule reports */

CREATE OR ALTER PROCEDURE dbo.USP_SALES_PRICERESOLVE
 @CustomerId BIGINT,@ProductId BIGINT,@PriceDate DATE,@ResultJson NVARCHAR(MAX) OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @Rate DECIMAL(18,4),@Source NVARCHAR(40),@Category NVARCHAR(30);
 SELECT @Category=Category FROM dbo.DealerCustomer WHERE Id=@CustomerId AND IsDeleted=0;
 SELECT @Rate=(SELECT TOP 1 d.Rate FROM dbo.DealerPriceList d WHERE d.CustomerId=@CustomerId AND d.ProductId=@ProductId AND d.Status=N'Active' AND d.IsDeleted=0 AND d.ValidFrom<=@PriceDate AND d.ValidUntil>=@PriceDate ORDER BY d.ValidFrom DESC,d.Id DESC);
 IF @Rate IS NOT NULL SET @Source=N'Dealer effective price';
 ELSE
 BEGIN
  SELECT @Rate=CASE WHEN @Category=N'Distributor' THEN DistributorPrice WHEN @Category=N'Retail' THEN RetailPrice ELSE DealerPrice END,@Source=CASE WHEN @Category=N'Distributor' THEN N'Distributor category price' WHEN @Category=N'Retail' THEN N'Retail category price' ELSE N'Dealer category price' END FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0;
  IF @Rate IS NULL OR @Rate=0 SELECT @Rate=StandardPrice,@Source=N'Standard price' FROM dbo.FinishedProduct WHERE Id=@ProductId AND IsDeleted=0;
 END
 SET @ResultJson=(SELECT @CustomerId AS customerId,@ProductId AS productId,COALESCE(@Rate,0) AS rate,@Source AS source FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 SET @Message=N'Sales price resolved.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_STOCKVALUATION_REPORT
 @SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 CREATE TABLE #RawValuation(MaterialId BIGINT,Code NVARCHAR(50),Name NVARCHAR(160),OnHand DECIMAL(18,3),WeightedAverageCost DECIMAL(18,4),StockValue DECIMAL(18,2));
 INSERT #RawValuation
 SELECT r.Id,r.Code,r.Name,s.OnHandQuantity,
 COALESCE((SELECT SUM(CASE WHEN m.MovementType IN(N'Purchase Inward',N'Adjust +',N'Opening') THEN m.Quantity*m.Rate ELSE 0 END)/NULLIF(SUM(CASE WHEN m.MovementType IN(N'Purchase Inward',N'Adjust +',N'Opening') THEN m.Quantity ELSE 0 END),0) FROM dbo.RawMaterialMovement m WHERE m.MaterialId=r.Id),0),
 ROUND(s.OnHandQuantity*COALESCE((SELECT SUM(CASE WHEN m.MovementType IN(N'Purchase Inward',N'Adjust +',N'Opening') THEN m.Quantity*m.Rate ELSE 0 END)/NULLIF(SUM(CASE WHEN m.MovementType IN(N'Purchase Inward',N'Adjust +',N'Opening') THEN m.Quantity ELSE 0 END),0) FROM dbo.RawMaterialMovement m WHERE m.MaterialId=r.Id),0),2)
 FROM dbo.RawMaterial r JOIN dbo.vw_RawMaterialStock s ON s.MaterialId=r.Id
 WHERE r.IsDeleted=0 AND (@SearchValue IS NULL OR r.Code LIKE N'%'+@SearchValue+N'%' OR r.Name LIKE N'%'+@SearchValue+N'%');
 SELECT @TotalRecord=COUNT_BIG(1) FROM #RawValuation;
 SET @ResultJson=(SELECT JSON_QUERY((SELECT MaterialId AS materialId,Code AS code,Name AS name,OnHand AS onHand,WeightedAverageCost AS weightedAverageCost,StockValue AS stockValue FROM #RawValuation ORDER BY Name OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH)) AS rawMaterials,
 JSON_QUERY((SELECT p.Id AS productId,p.Code AS code,p.Name AS name,s.OnHandQuantity AS onHand,p.StandardPrice AS finishedGoodsCost,ROUND(s.OnHandQuantity*p.StandardPrice,2) AS stockValue FROM dbo.FinishedProduct p JOIN dbo.vw_FinishedGoodsStock s ON s.ProductId=p.Id WHERE p.IsDeleted=0 AND (@SearchValue IS NULL OR p.Code LIKE N'%'+@SearchValue+N'%' OR p.Name LIKE N'%'+@SearchValue+N'%') ORDER BY p.Name FOR JSON PATH)) AS finishedGoods FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
 SET @ResultJson=COALESCE(@ResultJson,N'{"rawMaterials":[],"finishedGoods":[]}');
 SET @Message=N'Weighted-average raw valuation and finished-goods standard valuation calculated.';SET @IsSucceeded=1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.USP_WORKERPAYROLL_REPORT
 @FromDate DATE=NULL,@ToDate DATE=NULL,@SearchValue NVARCHAR(160)=NULL,@PageSize INT=200,@PageNo INT=1,
 @ResultJson NVARCHAR(MAX) OUTPUT,@TotalRecord BIGINT OUTPUT,@Message NVARCHAR(4000) OUTPUT,@IsSucceeded BIT OUTPUT
AS
BEGIN
 SET NOCOUNT ON;
 SELECT @PageSize=CASE WHEN @PageSize BETWEEN 1 AND 200 THEN @PageSize ELSE 200 END,@PageNo=CASE WHEN @PageNo>0 THEN @PageNo ELSE 1 END;
 SELECT @SearchValue=NULLIF(LTRIM(RTRIM(@SearchValue)),N'');
 SELECT @TotalRecord=COUNT_BIG(1) FROM dbo.Worker w WHERE w.IsDeleted=0 AND (@SearchValue IS NULL OR w.Name LIKE N'%'+@SearchValue+N'%');
 SET @ResultJson=(SELECT w.Id AS workerId,w.Name AS workerName,w.PayType AS payType,w.MonthlySalary AS monthlySalary,w.PieceRate AS pieceRate,
 COALESCE(att.AttendanceDays,0) AS attendanceDays,COALESCE(att.OvertimeHours,0) AS overtimeHours,COALESCE(piece.PieceQuantity,0) AS pieceQuantity,
 CASE WHEN w.PayType=N'Fixed Salary' THEN ROUND(w.MonthlySalary/26.0*(COALESCE(att.AttendanceDays,0))+w.MonthlySalary/26.0/8.0*COALESCE(att.OvertimeHours,0),2) ELSE ROUND(w.PieceRate*COALESCE(piece.PieceQuantity,0),2) END AS earned,
 COALESCE(pay.Paid,0) AS paid,
 CASE WHEN w.PayType=N'Fixed Salary' THEN ROUND(w.MonthlySalary/26.0*(COALESCE(att.AttendanceDays,0))+w.MonthlySalary/26.0/8.0*COALESCE(att.OvertimeHours,0),2)-COALESCE(pay.Paid,0) ELSE ROUND(w.PieceRate*COALESCE(piece.PieceQuantity,0),2)-COALESCE(pay.Paid,0) END AS pending
 FROM dbo.Worker w
 OUTER APPLY(SELECT SUM(CASE WHEN a.AttendanceStatus=N'Present' OR a.AttendanceStatus=N'Paid Leave' THEN 1.0 WHEN a.AttendanceStatus=N'Half Day' THEN 0.5 ELSE 0 END) AS AttendanceDays,SUM(COALESCE(a.OverTimeHours,0)) AS OvertimeHours FROM dbo.WorkerAttendance a WHERE a.WorkerId=w.Id AND a.IsDeleted=0 AND (@FromDate IS NULL OR a.AttendanceDate>=@FromDate) AND (@ToDate IS NULL OR a.AttendanceDate<=@ToDate)) att
 OUTER APPLY(SELECT SUM(pe.AcceptedQuantity) AS PieceQuantity FROM dbo.ProductionEntry pe WHERE pe.WorkerId=w.Id AND (@FromDate IS NULL OR pe.EntryDate>=@FromDate) AND (@ToDate IS NULL OR pe.EntryDate<=@ToDate)) piece
 OUTER APPLY(SELECT SUM(p.Amount) AS Paid FROM dbo.WorkerPayment p WHERE p.WorkerId=w.Id AND p.IsDeleted=0 AND (@FromDate IS NULL OR p.PaymentDate>=@FromDate) AND (@ToDate IS NULL OR p.PaymentDate<=@ToDate)) pay
 WHERE w.IsDeleted=0 AND (@SearchValue IS NULL OR w.Name LIKE N'%'+@SearchValue+N'%')
 ORDER BY w.Name OFFSET (@PageNo-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY FOR JSON PATH);
 SET @ResultJson=COALESCE(@ResultJson,N'[]');SET @Message=N'Worker payroll calculated.';SET @IsSucceeded=1;
END;
GO
