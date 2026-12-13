import type { AdminRole } from '../types/admin';

export type AdminModule =
  | 'dashboard'
  | 'orders'
  | 'orders_assign'
  | 'orders_cancel_refund'
  | 'workers'
  | 'workers_verify'
  | 'customers'
  | 'catalogue'
  | 'trust'
  | 'accounting'
  | 'team'
  | 'profile';

const MODULE_ROLES: Record<AdminModule, AdminRole[]> = {
  dashboard: ['owner', 'admin', 'support', 'finance'],
  orders: ['owner', 'admin', 'support', 'finance'],
  orders_assign: ['owner', 'admin', 'support'],
  orders_cancel_refund: ['owner', 'admin'],
  workers: ['owner', 'admin', 'support'],
  workers_verify: ['owner', 'admin'],
  customers: ['owner', 'admin', 'support'],
  catalogue: ['owner', 'admin'],
  trust: ['owner', 'admin', 'support'],
  accounting: ['owner', 'finance'],
  team: ['owner'],
  profile: ['owner', 'admin', 'support', 'finance'],
};

export function hasPermission(role: AdminRole, module: AdminModule): boolean {
  return MODULE_ROLES[module].includes(role);
}

export function roleLabel(role: AdminRole): string {
  switch (role) {
    case 'owner':
      return 'Owner';
    case 'admin':
      return 'Admin';
    case 'support':
      return 'Support';
    case 'finance':
      return 'Finance';
  }
}

export function requiresTwoFactor(role: AdminRole): boolean {
  return role === 'owner' || role === 'finance';
}

export const PERMISSION_MATRIX_ROWS: {
  label: string;
  owner: boolean;
  admin: boolean;
  support: boolean;
  finance: boolean;
}[] = [
  { label: 'Orders', owner: true, admin: true, support: true, finance: false },
  { label: 'Workers and KYC', owner: true, admin: true, support: false, finance: false },
  { label: 'Customers', owner: true, admin: true, support: true, finance: false },
  { label: 'Categories, locations', owner: true, admin: true, support: false, finance: false },
  { label: 'Accounting and payouts', owner: true, admin: false, support: false, finance: true },
  { label: 'Team and roles', owner: true, admin: false, support: false, finance: false },
];
