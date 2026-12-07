CREATE OR ALTER VIEW dbo.vw_FinishedGoodsStock
AS
SELECT p.Id AS ProductId,p.Code,p.Name,p.Unit,p.MinimumStock,p.OpeningStock,p.Barcode,
    CONVERT(DECIMAL(18,3),p.OpeningStock+COALESCE(SUM(CASE
        WHEN m.MovementType IN(N'Adjust +',N'Production Inward') THEN m.Quantity
        WHEN m.MovementType=N'Adjust -' OR m.MovementType=N'Outward' OR m.MovementType=N'Damaged' THEN -m.Quantity
        WHEN m.MovementType=N'Sales Return' AND m.Condition=N'Good' THEN m.Quantity ELSE 0 END),0)) AS OnHandQuantity,
    CONVERT(DECIMAL(18,3),COALESCE(SUM(CASE WHEN m.MovementType=N'Reserve' THEN m.Quantity WHEN m.MovementType=N'Release Reservation' THEN -m.Quantity ELSE 0 END),0)) AS ReservedQuantity,
    CONVERT(DECIMAL(18,3),COALESCE(SUM(CASE WHEN m.MovementType=N'Damaged' OR (m.MovementType=N'Sales Return' AND m.Condition=N'Damaged') THEN m.Quantity ELSE 0 END),0)) AS DamagedQuantity,
    CONVERT(DECIMAL(18,3),p.OpeningStock+COALESCE(SUM(CASE
        WHEN m.MovementType IN(N'Adjust +',N'Production Inward') THEN m.Quantity
        WHEN m.MovementType=N'Adjust -' OR m.MovementType=N'Outward' OR m.MovementType=N'Damaged' THEN -m.Quantity
        WHEN m.MovementType=N'Sales Return' AND m.Condition=N'Good' THEN m.Quantity ELSE 0 END),0)
        -COALESCE(SUM(CASE WHEN m.MovementType=N'Reserve' THEN m.Quantity WHEN m.MovementType=N'Release Reservation' THEN -m.Quantity ELSE 0 END),0)) AS AvailableQuantity
FROM dbo.FinishedProduct AS p LEFT JOIN dbo.FinishedGoodsMovement AS m ON m.ProductId=p.Id
WHERE p.IsDeleted=0
GROUP BY p.Id,p.Code,p.Name,p.Unit,p.MinimumStock,p.OpeningStock,p.Barcode;
GO
