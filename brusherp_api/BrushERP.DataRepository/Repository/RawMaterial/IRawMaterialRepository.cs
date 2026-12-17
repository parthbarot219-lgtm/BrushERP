using BrushERP.DataAccess.Model.Base;
using BrushERP.DataAccess.Model.Common;
using BrushERP.DataAccess.Model.RawMaterial;

namespace BrushERP.DataRepository.Repository.RawMaterial;

public interface IRawMaterialRepository
{
    Task<ApiResponse<IReadOnlyList<RawMaterialResponse>>> GetAll(RawMaterialListRequest request);
    Task<ApiResponse<IReadOnlyList<RawMaterialSupplierOption>>> GetSuppliers();
    Task<ApiResponse<RawMaterialResponse>> GetById(BaseIdRequest request);
    Task<ApiResponse<object>> Insert(RawMaterialInsertRequest request, long? userId);
    Task<ApiResponse<object>> Update(RawMaterialUpdateRequest request, long? userId);
    Task<ApiResponse<object>> Delete(BaseIdRequest request, long? userId);
}
