using System.Data;

namespace BrushERP.DataServices.Services.Dapper;

public interface IDapperService
{
    Task<IReadOnlyList<T>> QueryAsync<T>(string procedure, object? parameters = null, IDbTransaction? transaction = null);
    Task<T?> QuerySingleOrDefaultAsync<T>(string procedure, object? parameters = null, IDbTransaction? transaction = null);
    Task<int> ExecuteAsync(string procedure, object? parameters = null, IDbTransaction? transaction = null);
}
