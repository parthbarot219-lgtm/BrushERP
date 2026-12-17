import { environment } from '../../../environments/environment';

export const APIURL = environment.apiUrl;
export const APIEndPoint = {
  auth: { login: `${APIURL}/auth/login` },
  rawMaterial: {
    getAll: `${APIURL}/RawMaterial/GetAllRawMaterial`,
    suppliers: `${APIURL}/RawMaterial/GetSuppliers`,
    getById: `${APIURL}/RawMaterial/GetRawMaterialById`,
    insert: `${APIURL}/RawMaterial/InsertRawMaterial`,
    update: `${APIURL}/RawMaterial/UpdateRawMaterial`,
    delete: `${APIURL}/RawMaterial/DeleteRawMaterial`
  }
} as const;
