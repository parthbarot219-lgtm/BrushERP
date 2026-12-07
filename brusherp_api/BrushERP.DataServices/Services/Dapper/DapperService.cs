using System.Data;
using BrushERP.DataAccess.Utility;
using Dapper;

namespace BrushERP.DataServices.Services.Dapper;

public sealed class DapperService : IDapperService
{
    public async Task<IReadOnlyList<T>> QueryAsync<T>(string procedure, object? parameters = null, IDbTransaction? transaction = null)
    {
        await using var connection = DBConnection.CreateConnection();
        if (transaction is not null)
            return (await connection.QueryAsync<T>(procedure, parameters, transaction, commandType: CommandType.StoredProcedure)).AsList();
        return (await connection.QueryAsync<T>(procedure, parameters, commandType: CommandType.StoredProcedure)).AsList();
    }

    public async Task<T?> QuerySingleOrDefaultAsync<T>(string procedure, object? parameters = null, IDbTransaction? transaction = null)
    {
        await using var connection = DBConnection.CreateConnection();
        return await connection.QuerySingleOrDefaultAsync<T>(procedure, parameters, transaction, commandType: CommandType.StoredProcedure);
    }

    public async Task<int> ExecuteAsync(string procedure, object? parameters = null, IDbTransaction? transaction = null)
    {
        await using var connection = DBConnection.CreateConnection();
        return await connection.ExecuteAsync(procedure, parameters, transaction, commandType: CommandType.StoredProcedure);
    }
}
