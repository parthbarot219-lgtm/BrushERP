namespace BrushERP.API.Security;

[AttributeUsage(AttributeTargets.Class)]
public sealed class ModulePermissionAttribute(string moduleKey):Attribute
{
 public string ModuleKey { get; }=moduleKey;
}
