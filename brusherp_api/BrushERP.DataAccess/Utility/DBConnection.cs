using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;

namespace BrushERP.DataAccess.Utility;

public static class DBConnection
{
    private static string? _connectionString;

    public static void Initialize(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection");
        if (string.IsNullOrWhiteSpace(_connectionString))
            throw new InvalidOperationException("ConnectionStrings:DefaultConnection is required.");
    }

    public static SqlConnection CreateConnection() =>
        new(_connectionString ?? throw new InvalidOperationException("DBConnection is not initialized."));
}
