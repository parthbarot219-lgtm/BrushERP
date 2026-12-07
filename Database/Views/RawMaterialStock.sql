CREATE OR ALTER VIEW dbo.vw_RawMaterialStock
AS
SELECT rm.Id AS MaterialId,rm.Code,rm.Name,rm.Unit,rm.MinimumStock,rm.OpeningStock,rm.StorageLocation,
    CONVERT(DECIMAL(18,3),rm.OpeningStock+COALESCE(SUM(CASE m.MovementType
        WHEN N'Opening' THEN m.Quantity WHEN N'Purchase Inward' THEN m.Quantity WHEN N'Return from Production' THEN m.Quantity WHEN N'Adjust +' THEN m.Quantity
        WHEN N'Issue to Production' THEN -m.Quantity WHEN N'Packaging Consumption' THEN -m.Quantity WHEN N'Adjust -' THEN -m.Quantity WHEN N'Damaged' THEN -m.Quantity
        WHEN N'Return to Supplier' THEN -m.Quantity ELSE 0 END),0)) AS OnHandQuantity,
    CONVERT(DECIMAL(18,3),COALESCE(SUM(CASE WHEN m.MovementType=N'Damaged' THEN m.Quantity ELSE 0 END),0)) AS DamagedQuantity,
    CONVERT(DECIMAL(18,3),COALESCE(SUM(CASE WHEN m.MovementType=N'Return to Supplier' THEN m.Quantity ELSE 0 END),0)) AS SupplierReturnQuantity
FROM dbo.RawMaterial AS rm LEFT JOIN dbo.RawMaterialMovement AS m ON m.MaterialId=rm.Id
WHERE rm.IsDeleted=0
GROUP BY rm.Id,rm.Code,rm.Name,rm.Unit,rm.MinimumStock,rm.OpeningStock,rm.StorageLocation;
GO

CREATE OR ALTER VIEW dbo.vw_RawMaterialLocationStock
AS
WITH Movements AS
(
    SELECT rm.Id AS MaterialId,rm.StorageLocation AS Location,rm.OpeningStock AS Quantity
    FROM dbo.RawMaterial AS rm WHERE rm.IsDeleted=0 AND rm.StorageLocation IS NOT NULL
    UNION ALL
    SELECT m.MaterialId,
        CASE WHEN m.MovementType=N'Transfer' THEN m.FromLocation
             WHEN m.MovementType IN(N'Issue to Production',N'Packaging Consumption',N'Adjust -',N'Damaged',N'Return to Supplier') THEN m.FromLocation
             ELSE m.ToLocation END,
        CASE WHEN m.MovementType=N'Transfer' THEN -m.Quantity
             WHEN m.MovementType IN(N'Issue to Production',N'Packaging Consumption',N'Adjust -',N'Damaged',N'Return to Supplier') THEN -m.Quantity
             WHEN m.MovementType IN(N'Purchase Inward',N'Return from Production',N'Adjust +',N'Opening') THEN m.Quantity
             ELSE 0 END
    FROM dbo.RawMaterialMovement AS m
    UNION ALL
    SELECT MaterialId,ToLocation,Quantity FROM dbo.RawMaterialMovement WHERE MovementType=N'Transfer'
)
SELECT MaterialId,Location,CONVERT(DECIMAL(18,3),SUM(Quantity)) AS OnHandQuantity
FROM Movements WHERE Location IS NOT NULL GROUP BY MaterialId,Location;
GO
