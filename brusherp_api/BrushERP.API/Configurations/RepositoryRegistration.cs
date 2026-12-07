using BrushERP.DataRepository.Repository.RawMaterial;
using BrushERP.DataRepository.Repository.MasterData;
using BrushERP.DataRepository.Repository.Inventory;
using BrushERP.DataRepository.Repository.Purchasing;
using BrushERP.DataRepository.Repository.Manufacturing;
using BrushERP.DataRepository.Repository.Sales;
using BrushERP.DataRepository.Repository.Finance;
using BrushERP.DataServices.Services.Dapper;
using BrushERP.DataRepository.Repository.RolePermission;

namespace BrushERP.API.Configurations;

public static class RepositoryRegistration
{
    public static IServiceCollection AddRepositories(this IServiceCollection services)
    {
        services.AddTransient<IDapperService, DapperService>();
        services.AddScoped<IRawMaterialRepository, RawMaterialRepository>();
        services.AddScoped<IMasterDataRepository, MasterDataRepository>();
        services.AddScoped<IInventoryRepository, InventoryRepository>();
        services.AddScoped<IPurchasingRepository, PurchasingRepository>();
        services.AddScoped<IManufacturingRepository, ManufacturingRepository>();
        services.AddScoped<ISalesRepository, SalesRepository>();
        services.AddScoped<IFinanceRepository, FinanceRepository>();
        services.AddScoped<IRolePermissionRepository, RolePermissionRepository>();
        return services;
    }
}
