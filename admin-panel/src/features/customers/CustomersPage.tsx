import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Download, Repeat, UserCheck, UserPlus, UserX } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { Modal } from '../../components/Modal';
import { TablePageSkeleton } from '../../components/Skeleton';
import { StatusBadge } from '../../components/StatusBadge';
import { useToast } from '../../components/ToastProvider';
import type { AdminCustomer } from '../../types/admin';
import { exportRowsToCsv, formatInr, getInitials } from '../../utils/format';

export function CustomersPage() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const toast = useToast();
  const [selected, setSelected] = useState<AdminCustomer | null>(null);
  const [blockTarget, setBlockTarget] = useState<AdminCustomer | null>(null);
  const [blockReason, setBlockReason] = useState('');

  const { data: customers = [], isLoading } = useQuery({
    queryKey: ['admin-customers', user?.role],
    queryFn: () => adminApi.getCustomers(user!.role),
    enabled: Boolean(user),
  });

  const blockMut = useMutation({
    mutationFn: ({ id, reason }: { id: string; reason?: string }) =>
      adminApi.toggleCustomerBlock(user!.role, user!.name, id, reason),
    onSuccess: (c) => {
      qc.invalidateQueries({ queryKey: ['admin-customers'] });
      qc.invalidateQueries({ queryKey: ['admin-dashboard'] });
      setBlockTarget(null);
      setBlockReason('');
      toast.success(`${c.name} account ${c.status === 'blocked' ? 'blocked' : 'unblocked'}.`);
    },
  });

  const blockedCount = customers.filter((c) => c.status === 'blocked').length;
  const totalCount = customers.length + 125;

  const handleExport = () => {
    exportRowsToCsv(
      'zervgo-customers.csv',
      ['Name', 'Phone', 'City', 'Orders', 'Total Spent', 'Joined', 'Status'],
      customers.map((c) => [c.name, c.phone, c.city, c.ordersCount, formatInr(c.totalSpentPaise), c.joinedLabel, c.status])
    );
    toast.info(`Exported ${customers.length} customers to CSV.`);
  };

  if (isLoading && customers.length === 0) {
    return <TablePageSkeleton rows={6} withSummary />;
  }

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-extrabold">Customers</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Manage customer accounts, orders and blocks.
          </p>
        </div>
        <button type="button" onClick={handleExport} className="zg-btn-secondary px-4 py-2 text-[13px] inline-flex items-center gap-2 self-start">
          <Download className="w-4 h-4" />
          Export
        </button>
      </div>

      {/* Overview Card */}
      <section className="zg-card p-5">
        <h2 className="text-[14px] font-extrabold mb-4">Overview</h2>
        <div className="grid grid-cols-2 lg:grid-cols-4 divide-x" style={{ borderColor: 'var(--zg-line)' }}>
          <div className="px-4 py-1">
            <p className="text-[12px] font-semibold flex items-center gap-1.5" style={{ color: 'var(--zg-text-muted)' }}>
              <UserCheck className="w-3.5 h-3.5" style={{ color: 'var(--zg-red)' }} /> Total customers
            </p>
            <p className="text-[26px] font-extrabold mt-2">{totalCount}</p>
          </div>
          <div className="px-4 py-1" style={{ borderColor: 'var(--zg-line)' }}>
            <p className="text-[12px] font-semibold flex items-center gap-1.5" style={{ color: 'var(--zg-text-muted)' }}>
              <UserPlus className="w-3.5 h-3.5" style={{ color: 'var(--zg-success)' }} /> New this week
            </p>
            <p className="text-[26px] font-extrabold mt-2">12</p>
          </div>
          <div className="px-4 py-1" style={{ borderColor: 'var(--zg-line)' }}>
            <p className="text-[12px] font-semibold flex items-center gap-1.5" style={{ color: 'var(--zg-text-muted)' }}>
              <Repeat className="w-3.5 h-3.5" style={{ color: 'var(--zg-red)' }} /> Repeat rate
            </p>
            <p className="text-[26px] font-extrabold mt-2">46%</p>
          </div>
          <div className="px-4 py-1" style={{ borderColor: 'var(--zg-line)' }}>
            <p className="text-[12px] font-semibold flex items-center gap-1.5" style={{ color: 'var(--zg-text-muted)' }}>
              <UserX className="w-3.5 h-3.5" style={{ color: 'var(--zg-danger)' }} /> Blocked
            </p>
            <p className="text-[26px] font-extrabold mt-2">{blockedCount}</p>
          </div>
        </div>
      </section>

      {/* Table */}
      <div className="zg-card overflow-x-auto">
        <table className="w-full text-left border-collapse min-w-[780px]">
          <thead>
            <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
              <th className="py-3.5 px-4">Customer</th>
              <th className="py-3.5 px-4">City</th>
              <th className="py-3.5 px-4">Orders</th>
              <th className="py-3.5 px-4">Total spent</th>
              <th className="py-3.5 px-4">Joined</th>
              <th className="py-3.5 px-4">Status</th>
              <th className="py-3.5 px-4 text-right">Actions</th>
            </tr>
          </thead>
          <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
            {customers.map((c) => (
              <tr key={c.id} className="zg-row-hover" style={{ borderColor: 'var(--zg-line)' }}>
                  <td className="py-3.5 px-4">
                    <div className="flex items-center gap-3">
                      <span className="w-9 h-9 rounded-full flex items-center justify-center text-white text-[12px] font-extrabold shrink-0" style={{ backgroundColor: '#0E2E66' }}>
                        {getInitials(c.name)}
                      </span>
                      <div>
                        <p className="font-bold">{c.name}</p>
                        <p className="text-[11.5px]" style={{ color: 'var(--zg-text-muted)' }}>
                          {user?.role === 'support' ? c.phone.replace(/(\d{5})\s(\d{5})/, 'XXXXX $2') : c.phone}
                        </p>
                      </div>
                    </div>
                  </td>
                  <td className="py-3.5 px-4">{c.city}</td>
                  <td className="py-3.5 px-4 font-semibold">{c.ordersCount}</td>
                  <td className="py-3.5 px-4 font-extrabold">{formatInr(c.totalSpentPaise)}</td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>{c.joinedLabel}</td>
                  <td className="py-3.5 px-4">
                    <StatusBadge label={c.status === 'active' ? 'Active' : 'Blocked'} tone={c.status === 'active' ? 'success' : 'danger'} />
                  </td>
                  <td className="py-3.5 px-4">
                    <div className="flex items-center justify-end gap-2">
                      <button
                        type="button"
                        onClick={() => setSelected(c)}
                        className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                        style={{ minHeight: 32 }}
                      >
                        View
                      </button>
                      <button
                        type="button"
                        onClick={() => {
                          if (c.status === 'blocked') {
                            blockMut.mutate({ id: c.id });
                          } else {
                            setBlockTarget(c);
                          }
                        }}
                        className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                        style={{ minHeight: 32 }}
                      >
                        {c.status === 'blocked' ? 'Unblock' : 'Block'}
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
          </tbody>
        </table>
      </div>

      {/* View Customer Modal */}
      <Modal
        open={Boolean(selected)}
        onClose={() => setSelected(null)}
        title={selected?.name ?? ''}
        subtitle={`${selected?.city} · ${selected?.ordersCount} orders · Joined ${selected?.joinedLabel}`}
      >
        {selected && (
          <div className="space-y-4 text-[13px]">
            <div>
              <p className="font-extrabold mb-1">Saved addresses</p>
              <ul className="list-disc pl-5 space-y-1" style={{ color: 'var(--zg-text-secondary)' }}>
                {selected.addresses.map((addr, i) => (
                  <li key={i}>{addr}</li>
                ))}
              </ul>
            </div>
            <div>
              <p className="font-extrabold mb-1">Internal notes</p>
              <p style={{ color: 'var(--zg-text-secondary)' }}>{selected.notes || 'None'}</p>
            </div>
            {selected.blockReason && (
              <div className="p-3 rounded-xl" style={{ backgroundColor: 'var(--zg-danger-bg)', color: 'var(--zg-danger)' }}>
                <strong>Block reason:</strong> {selected.blockReason}
              </div>
            )}
          </div>
        )}
      </Modal>

      {/* Block Customer Modal */}
      <Modal
        open={Boolean(blockTarget)}
        onClose={() => setBlockTarget(null)}
        title={`Block ${blockTarget?.name}`}
        subtitle="Prevents login and new bookings; existing orders continue unless cancelled by admin."
      >
        <div className="space-y-3">
          <div>
            <label className="block text-[12px] font-bold mb-1">Reason (required)</label>
            <input
              value={blockReason}
              onChange={(e) => setBlockReason(e.target.value)}
              placeholder="e.g. Repeated unpaid cash orders"
              className="zg-input w-full px-3 py-2 text-[13.5px]"
            />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setBlockTarget(null)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button
              type="button"
              disabled={!blockReason.trim()}
              onClick={() => blockTarget && blockMut.mutate({ id: blockTarget.id, reason: blockReason })}
              className="zg-btn-destructive px-4 py-2 text-[13px]"
            >
              Confirm block
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
