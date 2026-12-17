export type MasterFieldType = 'text' | 'number' | 'date' | 'select' | 'checkbox' | 'file';
export interface MasterField { key: string; label: string; type?: MasterFieldType; required?: boolean; min?: number; step?: number | 'any'; options?: string[]; optionsSource?: string; optionDependsOn?: string; defaultValue?: string | number | boolean | null }
export interface MasterColumn { key: string; label: string }
export interface CoreMasterDefinition { entity: string; title: string; searchColumn: string; fields: MasterField[]; columns: MasterColumn[] }

const status: MasterField = { key: 'status', label: 'Status', type: 'select', required: true, options: ['Active', 'Inactive'], defaultValue: 'Active' };
const branch = { entity: 'company-branch', title: 'Company & Branch', searchColumn: 'Name', fields: [
  { key: 'parentId', label: 'Parent branch ID', type: 'number' as const, defaultValue: null },
  { key: 'name', label: 'Name', required: true },
  { key: 'type', label: 'Type', type: 'select' as const, required: true, options: ['Head Office', 'Branch', 'Godown'], defaultValue: 'Head Office' },
  { key: 'city', label: 'City' }, { key: 'state', label: 'State' }, { key: 'gstin', label: 'GSTIN' },
  { key: 'address', label: 'Address' }, { key: 'phone', label: 'Phone' }, { key: 'email', label: 'Email' },
  { key: 'status', label: 'Status', type: 'select' as const, required: true, options: ['Active', 'Pending', 'Inactive'], defaultValue: 'Active' }
], columns: [{ key: 'name', label: 'Name' }, { key: 'type', label: 'Type' }, { key: 'city', label: 'City' }, { key: 'state', label: 'State' }, { key: 'gstin', label: 'GSTIN' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const finishedProduct = { entity: 'finished-product', title: 'Finished Product Master', searchColumn: 'Name', fields: [
  { key: 'code', label: 'Code', required: true }, { key: 'name', label: 'Name', required: true },
  { key: 'categoryId', label: 'Category', type: 'select' as const, required: true, optionsSource: 'final-product-category', defaultValue: null },
  { key: 'subcategoryId', label: 'Subcategory', type: 'select' as const, optionsSource: 'final-product-subcategory', optionDependsOn: 'categoryId', defaultValue: null },
  { key: 'brand', label: 'Brand' }, { key: 'size', label: 'Size' }, { key: 'variant', label: 'Variant' },
  { key: 'unit', label: 'Unit', type: 'select' as const, required: true, options: ['Pcs', 'Dozen', 'Box', 'Carton', 'Set'], defaultValue: 'Pcs' },
  { key: 'barcode', label: 'Barcode' }, { key: 'hsn', label: 'HSN' },
  { key: 'gstPercent', label: 'GST %', type: 'number' as const, min: 0, step: 0.01 },
  { key: 'standardPrice', label: 'Standard price', type: 'number' as const, min: 0, step: 0.01 },
  { key: 'dealerPrice', label: 'Dealer price', type: 'number' as const, min: 0, step: 0.01 },
  { key: 'distributorPrice', label: 'Distributor price', type: 'number' as const, min: 0, step: 0.01 },
  { key: 'retailPrice', label: 'Retail price', type: 'number' as const, min: 0, step: 0.01 },
  { key: 'minimumStock', label: 'Minimum stock', type: 'number' as const, min: 0, step: 0.001 },
  { key: 'openingStock', label: 'Opening stock', type: 'number' as const, min: 0, step: 0.001 },
  { key: 'packConfiguration', label: 'Pack configuration' }, { key: 'imageUrl', label: 'Product image URL', type: 'text' as const }, status
], columns: [{ key: 'code', label: 'Code' }, { key: 'name', label: 'Product' }, { key: 'category', label: 'Category' }, { key: 'subcategoryName', label: 'Subcategory' }, { key: 'size', label: 'Size' }, { key: 'unit', label: 'Unit' }, { key: 'dealerPrice', label: 'Dealer price' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const rawMaterialCategory = { entity: 'raw-material-category', title: 'Raw Material Categories', searchColumn: 'Name', fields: [
  { key: 'name', label: 'Category name', required: true }, status
], columns: [{ key: 'name', label: 'Category' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const rawMaterialSubcategory = { entity: 'raw-material-subcategory', title: 'Raw Material Subcategories', searchColumn: 'Name', fields: [
  { key: 'categoryId', label: 'Raw material category', type: 'select' as const, required: true, optionsSource: 'raw-material-category', defaultValue: null },
  { key: 'name', label: 'Subcategory name', required: true }, status
], columns: [{ key: 'categoryName', label: 'Category' }, { key: 'name', label: 'Subcategory' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const finalProductCategory = { entity: 'final-product-category', title: 'Final Product Categories', searchColumn: 'Name', fields: [
  { key: 'name', label: 'Category name', required: true }, status
], columns: [{ key: 'name', label: 'Category' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const finalProductSubcategory = { entity: 'final-product-subcategory', title: 'Final Product Subcategories', searchColumn: 'Name', fields: [
  { key: 'categoryId', label: 'Final product category', type: 'select' as const, required: true, optionsSource: 'final-product-category', defaultValue: null },
  { key: 'name', label: 'Subcategory name', required: true }, status
], columns: [{ key: 'categoryName', label: 'Category' }, { key: 'name', label: 'Subcategory' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const supplier = { entity: 'supplier', title: 'Suppliers', searchColumn: 'Name', fields: [
  { key: 'name', label: 'Name', required: true }, { key: 'contactPerson', label: 'Contact person' }, { key: 'phone', label: 'Phone' },
  { key: 'email', label: 'Email' }, { key: 'gstin', label: 'GSTIN' }, { key: 'address', label: 'Address' },
  { key: 'city', label: 'City' }, { key: 'state', label: 'State' },
  { key: 'paymentTerms', label: 'Payment terms', type: 'select' as const, required: true, options: ['Advance', '7 days', '15 days', '30 days'], defaultValue: 'Advance' },
  { key: 'openingBalance', label: 'Opening balance', type: 'number' as const, step: 0.01 }, status
], columns: [{ key: 'name', label: 'Supplier' }, { key: 'contactPerson', label: 'Contact' }, { key: 'phone', label: 'Phone' }, { key: 'city', label: 'City' }, { key: 'paymentTerms', label: 'Terms' }, { key: 'openingBalance', label: 'Opening balance' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const dealer = { entity: 'dealer-customer', title: 'Dealers & Customers', searchColumn: 'BusinessName', fields: [
  { key: 'code', label: 'Code', required: true }, { key: 'businessName', label: 'Business name', required: true },
  { key: 'contactPerson', label: 'Contact person' }, { key: 'mobile', label: 'Mobile' }, { key: 'whatsapp', label: 'WhatsApp' },
  { key: 'email', label: 'Email' }, { key: 'gstin', label: 'GSTIN' }, { key: 'state', label: 'State' },
  { key: 'city', label: 'City' }, { key: 'address', label: 'Address' },
  { key: 'creditLimit', label: 'Credit limit', type: 'number' as const, min: 0, step: 0.01 },
  { key: 'paymentTerms', label: 'Payment terms', type: 'select' as const, required: true, options: ['Advance', 'Cash on delivery', '7 days', '15 days', '30 days', '45 days'], defaultValue: 'Advance' },
  { key: 'category', label: 'Category', type: 'select' as const, required: true, options: ['Dealer', 'Distributor', 'Retail', 'Retail Customer'], defaultValue: 'Dealer' },
  { key: 'openingBalance', label: 'Opening balance', type: 'number' as const, step: 0.01 }, status
], columns: [{ key: 'code', label: 'Code' }, { key: 'businessName', label: 'Business name' }, { key: 'contactPerson', label: 'Contact' }, { key: 'city', label: 'City' }, { key: 'category', label: 'Category' }, { key: 'creditLimit', label: 'Credit limit' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const worker = { entity: 'worker', title: 'Workers', searchColumn: 'Name', fields: [
  { key: 'name', label: 'Name', required: true }, { key: 'phone', label: 'Phone' }, { key: 'address', label: 'Address' },
  { key: 'joiningDate', label: 'Joining date', type: 'date' as const },
  { key: 'payType', label: 'Pay type', type: 'select' as const, required: true, options: ['Fixed Salary', 'Piece Rate'], defaultValue: 'Fixed Salary' },
  { key: 'monthlySalary', label: 'Monthly salary', type: 'number' as const, min: 0, step: 0.01 },
  { key: 'pieceRate', label: 'Piece rate', type: 'number' as const, min: 0, step: 0.0001 }, status
], columns: [{ key: 'name', label: 'Worker' }, { key: 'phone', label: 'Phone' }, { key: 'joiningDate', label: 'Joining date' }, { key: 'payType', label: 'Pay type' }, { key: 'monthlySalary', label: 'Salary' }, { key: 'pieceRate', label: 'Piece rate' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const account = { entity: 'chart-of-account', title: 'Chart of Accounts', searchColumn: 'Name', fields: [
  { key: 'code', label: 'Code', required: true }, { key: 'name', label: 'Name', required: true },
  { key: 'accountGroup', label: 'Group', type: 'select' as const, required: true, options: ['Assets', 'Liabilities', 'Capital', 'Income', 'Expenses'], defaultValue: 'Assets' },
  { key: 'subgroup', label: 'Subgroup' }, { key: 'openingBalance', label: 'Opening balance', type: 'number' as const, step: 0.01 },
  { key: 'isSystem', label: 'System account', type: 'checkbox' as const, defaultValue: false }, status
], columns: [{ key: 'code', label: 'Code' }, { key: 'name', label: 'Account' }, { key: 'accountGroup', label: 'Group' }, { key: 'subgroup', label: 'Subgroup' }, { key: 'openingBalance', label: 'Opening balance' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

const appUser = { entity: 'app-user', title: 'Users & Roles', searchColumn: 'FullName', fields: [
  { key: 'username', label: 'Username', required: true },
  { key: 'fullName', label: 'Full name', required: true },
  { key: 'password', label: 'Password (required for new; leave blank to keep existing)' },
  { key: 'phone', label: 'Phone' },
  { key: 'role', label: 'Role', type: 'select' as const, required: true, options: ['Owner','Accountant','Store Manager','Production Supervisor','Worker'], defaultValue: 'Worker' },
  status
], columns: [{ key: 'username', label: 'Username' }, { key: 'fullName', label: 'Full name' }, { key: 'role', label: 'Role' }, { key: 'phone', label: 'Phone' }, { key: 'status', label: 'Status' }] } satisfies CoreMasterDefinition;

export const CORE_MASTERS: Record<string, CoreMasterDefinition> = Object.fromEntries([branch, finishedProduct, rawMaterialCategory, rawMaterialSubcategory, finalProductCategory, finalProductSubcategory, supplier, dealer, worker, account, appUser].map(item => [item.entity, item]));
