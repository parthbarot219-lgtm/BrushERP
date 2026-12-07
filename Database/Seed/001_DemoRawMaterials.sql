/* DEVELOPMENT DEMO DATA copied from the supplied BrushERP HTML reference. Not production inventory truth. */
SET NOCOUNT ON;
INSERT dbo.RawMaterial(Code,Name,Category,Unit,PurchaseRate,GstPercent,Hsn,MinimumStock,OpeningStock,PreferredSupplier,StorageLocation,Status)
SELECT v.Code,v.Name,v.Category,v.Unit,v.PurchaseRate,v.GstPercent,v.Hsn,v.MinimumStock,v.OpeningStock,v.PreferredSupplier,v.StorageLocation,N'Active'
FROM (VALUES
    (N'RM-001',N'Natural Bristles',N'Bristles',N'Kg',CONVERT(DECIMAL(18,4),950),CONVERT(DECIMAL(5,2),12),NULL,CONVERT(DECIMAL(18,3),50),CONVERT(DECIMAL(18,3),20),N'Rajkot Bristles',N'Rack A1'),
    (N'RM-002',N'Synthetic Bristles',N'Bristles',N'Kg',CONVERT(DECIMAL(18,4),420),CONVERT(DECIMAL(5,2),12),NULL,CONVERT(DECIMAL(18,3),50),CONVERT(DECIMAL(18,3),40),N'Rajkot Bristles',N'Rack A2'),
    (N'RM-003',N'Wooden Handles',N'Handles',N'Pcs',CONVERT(DECIMAL(18,4),4),CONVERT(DECIMAL(5,2),18),NULL,CONVERT(DECIMAL(18,3),1000),CONVERT(DECIMAL(18,3),2000),NULL,N'Rack B1'),
    (N'RM-004',N'Ferrule (Patra)',N'Ferrule',N'Pcs',CONVERT(DECIMAL(18,4),2.5),CONVERT(DECIMAL(5,2),18),NULL,CONVERT(DECIMAL(18,3),2000),CONVERT(DECIMAL(18,3),3000),NULL,N'Rack B2'),
    (N'RM-005',N'Adhesive Glue',N'Adhesive',N'Kg',CONVERT(DECIMAL(18,4),180),CONVERT(DECIMAL(5,2),18),NULL,CONVERT(DECIMAL(18,3),20),CONVERT(DECIMAL(18,3),30),NULL,N'Rack C1')
) AS v(Code,Name,Category,Unit,PurchaseRate,GstPercent,Hsn,MinimumStock,OpeningStock,PreferredSupplier,StorageLocation)
WHERE NOT EXISTS (SELECT 1 FROM dbo.RawMaterial r WHERE r.Code=v.Code);
GO
