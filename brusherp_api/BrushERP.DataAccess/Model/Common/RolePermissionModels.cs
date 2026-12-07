using System.ComponentModel.DataAnnotations;

namespace BrushERP.DataAccess.Model.Common;

public sealed class RolePermissionRow
{
 public long RoleId { get; init; }
 public string RoleName { get; init; }="";
 public bool IsAdmin { get; init; }
 public string ModuleKey { get; init; }="";
 public bool CanView { get; init; }
 public bool CanAdd { get; init; }
 public bool CanEdit { get; init; }
 public bool CanDelete { get; init; }
 public bool CanPrint { get; init; }
 public bool CanExport { get; init; }
}

public sealed class RolePermissionInput
{
 [Required, StringLength(80)] public string ModuleKey { get; init; }="";
 public bool CanView { get; init; }
 public bool CanAdd { get; init; }
 public bool CanEdit { get; init; }
 public bool CanDelete { get; init; }
 public bool CanPrint { get; init; }
 public bool CanExport { get; init; }
}

public sealed class RolePermissionsRequest
{
 [Required, MinLength(1)] public RolePermissionInput[] Permissions { get; init; }=[];
}

public sealed class RoleCreateRequest
{
 [Required, StringLength(80)] public string Name { get; init; }="";
}

public sealed class RoleUpdateRequest
{
 [Range(1,long.MaxValue)] public long Id { get; init; }
 [Required, StringLength(80)] public string Name { get; init; }="";
 public bool IsActive { get; init; }=true;
}
