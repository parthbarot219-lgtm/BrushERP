/* DEVELOPMENT DEMO DATA copied from the supplied BrushERP HTML reference. These rows are not production master data. */
SET NOCOUNT ON;

IF NOT EXISTS(SELECT 1 FROM dbo.CompanyBranch WHERE Name=N'Siddhi Swastik Brush' AND IsDeleted=0)
    INSERT dbo.CompanyBranch(Name,Type,City,State,Status) VALUES(N'Siddhi Swastik Brush',N'Head Office',N'Ahmedabad',N'Gujarat',N'Active');

INSERT dbo.FinishedProduct(Code,Name,Category,Brand,Size,Variant,Unit,Barcode,Hsn,GstPercent,StandardPrice,DealerPrice,DistributorPrice,RetailPrice,MinimumStock,OpeningStock,PackConfiguration,Status)
SELECT v.Code,v.Name,v.Category,v.Brand,v.Size,v.Variant,v.Unit,v.Barcode,v.Hsn,v.GstPercent,v.StandardPrice,v.DealerPrice,v.DistributorPrice,v.RetailPrice,v.MinimumStock,v.OpeningStock,v.PackConfiguration,N'Active'
FROM (VALUES
    (N'FG-025',N'Paint Brush 25 mm',N'Paint Brushes',N'Siddhi Swastik',N'25 mm',N'Standard',N'Pcs',N'8901234500012',NULL,CONVERT(DECIMAL(5,2),18),CONVERT(DECIMAL(18,2),18),CONVERT(DECIMAL(18,2),17),CONVERT(DECIMAL(18,2),16),CONVERT(DECIMAL(18,2),22),CONVERT(DECIMAL(18,3),500),CONVERT(DECIMAL(18,3),0),N'12 pcs/box - 10 box/carton'),
    (N'FG-050',N'Paint Brush 50 mm',N'Paint Brushes',N'Siddhi Swastik',N'50 mm',N'Standard',N'Pcs',N'8901234500029',NULL,CONVERT(DECIMAL(5,2),18),CONVERT(DECIMAL(18,2),32),CONVERT(DECIMAL(18,2),30),CONVERT(DECIMAL(18,2),28),CONVERT(DECIMAL(18,2),40),CONVERT(DECIMAL(18,3),300),CONVERT(DECIMAL(18,3),400),N'6 pcs/box - 8 box/carton'),
    (N'FG-R09',N'Paint Roller 9 in',N'Paint Rollers',N'Siddhi Swastik',N'9 in',N'Standard',N'Pcs',N'8901234500036',NULL,CONVERT(DECIMAL(5,2),18),CONVERT(DECIMAL(18,2),42),CONVERT(DECIMAL(18,2),40),CONVERT(DECIMAL(18,2),38),CONVERT(DECIMAL(18,2),55),CONVERT(DECIMAL(18,3),300),CONVERT(DECIMAL(18,3),420),N'6 pcs/box - 8 box/carton')
) AS v(Code,Name,Category,Brand,Size,Variant,Unit,Barcode,Hsn,GstPercent,StandardPrice,DealerPrice,DistributorPrice,RetailPrice,MinimumStock,OpeningStock,PackConfiguration)
WHERE NOT EXISTS(SELECT 1 FROM dbo.FinishedProduct p WHERE p.Code=v.Code);

INSERT dbo.Supplier(Name,ContactPerson,Phone,Email,Gstin,Address,City,State,PaymentTerms,OpeningBalance,Status)
SELECT v.Name,v.ContactPerson,v.Phone,v.Email,v.Gstin,v.Address,v.City,v.State,v.PaymentTerms,v.OpeningBalance,N'Active'
FROM (VALUES
    (N'Rajkot Bristles',N'Mr Mehta',N'9800000001',NULL,N'24AAAAA0000A1Z5',N'GIDC Rajkot',N'Rajkot',N'Gujarat',N'30 days',CONVERT(DECIMAL(18,2),18000)),
    (N'Morbi Wood Works',N'Mr Patel',N'9800000004',NULL,N'24CCCCC2222C1Z8',N'Morbi Road',N'Morbi',N'Gujarat',N'15 days',CONVERT(DECIMAL(18,2),0)),
    (N'Ahmedabad Packers',N'Ms Shah',N'9800000005',NULL,N'24BBBBB1111B1Z2',N'Naroda',N'Ahmedabad',N'Gujarat',N'Advance',CONVERT(DECIMAL(18,2),0))
) AS v(Name,ContactPerson,Phone,Email,Gstin,Address,City,State,PaymentTerms,OpeningBalance)
WHERE NOT EXISTS(SELECT 1 FROM dbo.Supplier s WHERE s.Name=v.Name AND s.IsDeleted=0);

INSERT dbo.DealerCustomer(Code,BusinessName,ContactPerson,Mobile,Whatsapp,Email,Gstin,State,City,Address,CreditLimit,PaymentTerms,Category,OpeningBalance,Status)
SELECT v.Code,v.BusinessName,v.ContactPerson,v.Mobile,v.Whatsapp,v.Email,v.Gstin,v.State,v.City,v.Address,v.CreditLimit,v.PaymentTerms,v.Category,v.OpeningBalance,N'Active'
FROM (VALUES
    (N'DLR-001',N'Patel Paints',N'Mr Patel',N'9800000002',N'9800000002',NULL,N'24BBBBB1111B1Z2',N'Gujarat',N'Surat',N'Ring Road Surat',CONVERT(DECIMAL(18,2),50000),N'15 days',N'Dealer',CONVERT(DECIMAL(18,2),12000)),
    (N'DLR-002',N'Shah Hardware',N'Mr Shah',N'9800000003',N'9800000003',NULL,N'24DDDDD3333D1Z9',N'Gujarat',N'Vadodara',N'Alkapuri Vadodara',CONVERT(DECIMAL(18,2),15000),N'30 days',N'Distributor',CONVERT(DECIMAL(18,2),0)),
    (N'DLR-003',N'Mumbai Color Mart',N'Ms Desai',N'9800000020',N'9800000020',NULL,N'27EEEEE4444E1Z3',N'Maharashtra',N'Mumbai',N'Dadar Mumbai',CONVERT(DECIMAL(18,2),80000),N'30 days',N'Distributor',CONVERT(DECIMAL(18,2),0))
) AS v(Code,BusinessName,ContactPerson,Mobile,Whatsapp,Email,Gstin,State,City,Address,CreditLimit,PaymentTerms,Category,OpeningBalance)
WHERE NOT EXISTS(SELECT 1 FROM dbo.DealerCustomer d WHERE d.Code=v.Code);

INSERT dbo.Worker(Name,Phone,Address,JoiningDate,PayType,MonthlySalary,PieceRate,Status)
SELECT v.Name,v.Phone,v.Address,NULL,v.PayType,v.MonthlySalary,v.PieceRate,N'Active'
FROM (VALUES
    (N'Ramesh',N'9800000010',N'Naroda Ahmedabad',N'Piece Rate',CONVERT(DECIMAL(18,2),0),CONVERT(DECIMAL(18,4),1.5)),
    (N'Suresh',N'9800000011',N'Vatva Ahmedabad',N'Fixed Salary',CONVERT(DECIMAL(18,2),12000),CONVERT(DECIMAL(18,4),0))
) AS v(Name,Phone,Address,PayType,MonthlySalary,PieceRate)
WHERE NOT EXISTS(SELECT 1 FROM dbo.Worker w WHERE w.Name=v.Name AND w.Phone=v.Phone AND w.IsDeleted=0);
GO
