IF OBJECT_ID(N'dbo.WorkerAttendance', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.WorkerAttendance
    (
        Id BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_WorkerAttendance PRIMARY KEY,
        WorkerId BIGINT NOT NULL,
        AttendanceDate DATE NOT NULL,
        AttendanceStatus NVARCHAR(20) NOT NULL,
        OverTimeHours DECIMAL(5,2) NOT NULL CONSTRAINT DF_WorkerAttendance_OverTimeHours DEFAULT(0),
        Remarks NVARCHAR(500) NULL,
        IsDeleted BIT NOT NULL CONSTRAINT DF_WorkerAttendance_IsDeleted DEFAULT(0),
        CreatedBy BIGINT NULL,
        CreatedAt DATETIME2(3) NOT NULL CONSTRAINT DF_WorkerAttendance_CreatedAt DEFAULT(SYSUTCDATETIME()),
        CONSTRAINT FK_WorkerAttendance_Worker FOREIGN KEY(WorkerId) REFERENCES dbo.Worker(Id),
        CONSTRAINT UQ_WorkerAttendance_WorkerDate UNIQUE(WorkerId,AttendanceDate),
        CONSTRAINT CK_WorkerAttendance_Status CHECK(AttendanceStatus IN(N'Present',N'Half Day',N'Absent',N'Paid Leave')),
        CONSTRAINT CK_WorkerAttendance_Overtime CHECK(OverTimeHours>=0)
    );
    CREATE INDEX IX_WorkerAttendance_Date ON dbo.WorkerAttendance(AttendanceDate,WorkerId) WHERE IsDeleted=0;
END;
GO
