namespace BrushERP.DataRepository.Repository.MasterData;

public sealed record MasterEntityDefinition(string Key, string ProcedurePrefix, string DisplayName);

public static class MasterEntityRegistry
{
    private static readonly IReadOnlyDictionary<string, MasterEntityDefinition> Entities =
        new Dictionary<string, MasterEntityDefinition>(StringComparer.OrdinalIgnoreCase)
        {
            ["company-branch"] = new("company-branch", "COMPANYBRANCH", "Company & Branch"),
            ["finished-product"] = new("finished-product", "FINISHEDPRODUCT", "Finished Product Master"),
            ["raw-material-category"] = new("raw-material-category", "RAWMATERIALCATEGORY", "Raw Material Category"),
            ["raw-material-subcategory"] = new("raw-material-subcategory", "RAWMATERIALSUBCATEGORY", "Raw Material Subcategory"),
            ["final-product-category"] = new("final-product-category", "FINALPRODUCTCATEGORY", "Final Product Category"),
            ["final-product-subcategory"] = new("final-product-subcategory", "FINALPRODUCTSUBCATEGORY", "Final Product Subcategory"),
            ["supplier"] = new("supplier", "SUPPLIER", "Supplier"),
            ["dealer-customer"] = new("dealer-customer", "DEALERCUSTOMER", "Dealer & Customer"),
            ["worker"] = new("worker", "WORKER", "Worker"),
            ["chart-of-account"] = new("chart-of-account", "CHARTOFACCOUNT", "Chart of Accounts")
            ,["app-user"] = new("app-user", "APPUSER", "Users & Roles")
        };

    public static bool TryResolve(string key, out MasterEntityDefinition definition) => Entities.TryGetValue(key, out definition!);
    public static IEnumerable<MasterEntityDefinition> All => Entities.Values;
}
