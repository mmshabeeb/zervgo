import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useSearchParams } from 'react-router-dom';
import { Download, Plus } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { Modal } from '../../components/Modal';
import { StageBar } from '../../components/StageBar';
import { orderBucketLabel, orderTone, StatusBadge } from '../../components/StatusBadge';
import { exportRowsToCsv, formatInr } from '../../utils/format';

export function OrdersPage() {
  const { user, can } = useAuth();
  const qc = useQueryClient();
  const [searchParams, setSearchParams] = useSearchParams();
  const [manualOpen, setManualOpen] = useState(false);

  const bucket = searchParams.get('status') ?? 'all';
  const category = searchParams.get('category') ?? 'all';
  const city = searchParams.get('city') ?? 'all';
  const q = searchParams.get('q') ?? '';

  const [form, setForm] = useState({
    customerName: '',
    customerPhone: '+91 ',
    serviceName: 'AC repair',
    city: 'Bengaluru',
    address: '',
    notes: '',
    hours: 2,
  });

  const { data, isLoading } = useQuery({
    queryKey: ['admin-orders', user?.role, bucket, category, city, q],
    queryFn: () => adminApi.getOrders(user!.role, { bucket, category, city, q }),
    enabled: Boolean(user),
  });

  const createMutation = useMutation({
    mutationFn: () => adminApi.createManualOrder(user!.role, user!.name, form),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-orders'] });
      qc.invalidateQueries({ queryKey: ['admin-dashboard'] });
      setManualOpen(false);
      setForm({ customerName: '', customerPhone: '+91 ', serviceName: 'AC repair', city: 'Bengaluru', address: '', notes: '', hours: 2 });
    },
  });

  const updateParam = (key: string, val: string) => {
    const next = new URLSearchParams(searchParams);
    if (!val || val === 'all') next.delete(key);
    else next.set(key, val);
    setSearchParams(next);
  };

  const handleExport = () => {
    if (!data) return;
    exportRowsToCsv(
      'zervgo-orders.csv',
      ['Order ID', 'Customer', 'Worker', 'Service', 'City', 'Schedule', 'Amount (INR)', 'Stage', 'Status'],
      data.items.slice(0, 10000).map((o) => [
        o.id,
        o.customerName,
        o.workerName ?? 'Unassigned',
        o.serviceName,
        o.city,
        o.scheduleLabel,
        formatInr(o.totalPaise),
        `${o.stage}/6`,
        orderBucketLabel(o.uiBucket),
      ])
    );
  };

  const chips = [
    { key: 'all', label: `All ${data?.counts.all ?? 0}` },
    { key: 'pending_assignment', label: `Pending assignment ${data?.counts.pending_assignment ?? 0}` },
    { key: 'in_progress', label: `In progress ${data?.counts.in_progress ?? 0}` },
    { key: 'completed', label: `Completed ${data?.counts.completed ?? 0}` },
    { key: 'cancelled', label: `Cancelled ${data?.counts.cancelled ?? 0}` },
  ];

  const handleCreateSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    createMutation.mutate();
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-extrabold">Orders</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Track every booking across its six stages, assign workers and handle exceptions.
          </p>
        </div>
        <div className="flex items-center gap-3">
          <button type="button" onClick={handleExport} className="zg-btn-secondary px-4 py-2 text-[13px] inline-flex items-center gap-2">
            <Download className="w-4 h-4" />
            Export CSV
          </button>
          {can('orders_assign') && (
            <button type="button" onClick={() => setManualOpen(true)} className="zg-btn-primary px-4 py-2 text-[13px] inline-flex items-center gap-2">
              <Plus className="w-4 h-4" />
              Create manual order
            </button>
          )}
        </div>
      </div>

      {/* Filters & Status Chips */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-wrap items-center gap-2">
          {chips.map((c) => {
            const active = bucket === c.key;
            return (
              <button
                key={c.key}
                type="button"
                onClick={() => updateParam('status', c.key)}
                className="zg-chip px-3.5 py-2 text-[12.5px] font-bold border transition-colors"
                style={{
                  backgroundColor: active ? 'var(--zg-red)' : 'var(--zg-surface)',
                  borderColor: active ? 'var(--zg-red)' : 'var(--zg-line)',
                  color: active ? '#FFFFFF' : 'var(--zg-text-secondary)',
                }}
              >
                {c.label}
              </button>
            );
          })}
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <select
            aria-label="Filter by category"
            value={category}
            onChange={(e) => updateParam('category', e.target.value)}
            className="zg-input px-3 py-2 text-[12.5px] font-semibold"
          >
            <option value="all">Category: All</option>
            <option value="AC repair">AC repair</option>
            <option value="Electrician">Electrician</option>
            <option value="Plumber">Plumber</option>
            <option value="Cleaner">Cleaner</option>
            <option value="Cook">Cook</option>
            <option value="Driver">Driver</option>
          </select>

          <select
            aria-label="Filter by city"
            value={city}
            onChange={(e) => updateParam('city', e.target.value)}
            className="zg-input px-3 py-2 text-[12.5px] font-semibold"
          >
            <option value="all">City: All</option>
            <option value="Bengaluru">Bengaluru</option>
            <option value="Hyderabad">Hyderabad</option>
            <option value="Mumbai">Mumbai</option>
            <option value="Pune">Pune</option>
          </select>
        </div>
      </div>

      {/* Orders Table */}
      <div className="zg-card overflow-x-auto">
        {isLoading ? (
          <div className="p-8 text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>Loading orders...</div>
        ) : (
          <table className="w-full text-left border-collapse min-w-[820px]">
            <thead>
              <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
                <th className="py-3.5 px-4">Order</th>
                <th className="py-3.5 px-4">Customer</th>
                <th className="py-3.5 px-4">Worker</th>
                <th className="py-3.5 px-4">Service</th>
                <th className="py-3.5 px-4">Schedule</th>
                <th className="py-3.5 px-4">Amount</th>
                <th className="py-3.5 px-4">Stage</th>
                <th className="py-3.5 px-4">Status</th>
                <th className="py-3.5 px-4 text-right">Action</th>
              </tr>
            </thead>
            <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
              {data?.items.map((o) => (
                <tr key={o.id} className="hover:bg-black/[0.02] dark:hover:bg-white/[0.02]" style={{ borderColor: 'var(--zg-line)' }}>
                  <td className="py-3.5 px-4 font-extrabold">{o.id}</td>
                  <td className="py-3.5 px-4 font-semibold">{o.customerName}</td>
                  <td className="py-3.5 px-4">
                    {o.workerName ? (
                      <span className="font-semibold">{o.workerName}</span>
                    ) : (
                      <StatusBadge label="Unassigned" tone="warning" />
                    )}
                  </td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>{o.serviceName}</td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>{o.scheduleLabel}</td>
                  <td className="py-3.5 px-4 font-extrabold">{formatInr(o.totalPaise)}</td>
                  <td className="py-3.5 px-4">
                    <StageBar stage={o.stage} cancelled={o.uiBucket === 'cancelled'} />
                  </td>
                  <td className="py-3.5 px-4">
                    <StatusBadge label={orderBucketLabel(o.uiBucket)} tone={orderTone(o.uiBucket)} />
                  </td>
                  <td className="py-3.5 px-4 text-right">
                    <Link
                      to={`/orders/${o.id}`}
                      className="zg-btn-secondary px-3 py-1.5 text-[12px] inline-flex items-center"
                      style={{ minHeight: 32 }}
                    >
                      View
                    </Link>
                  </td>
                </tr>
              ))}
              {data?.items.length === 0 && (
                <tr>
                  <td colSpan={9} className="py-8 text-center text-[13.5px]" style={{ color: 'var(--zg-text-muted)' }}>
                    No orders match the current filters.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        )}
      </div>

      {/* Create Manual Order Modal */}
      <Modal
        open={manualOpen}
        onClose={() => setManualOpen(false)}
        title="Create manual order"
        subtitle="Create a booking on behalf of a customer by phone."
      >
        <form onSubmit={handleCreateSubmit} className="space-y-3.5">
          <div>
            <label className="block text-[12px] font-bold mb-1">Customer name</label>
            <input
              required
              value={form.customerName}
              onChange={(e) => setForm({ ...form, customerName: e.target.value })}
              placeholder="e.g. Aarav Mehta"
              className="zg-input w-full px-3 py-2 text-[13.5px]"
            />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-[12px] font-bold mb-1">Phone</label>
              <input
                required
                value={form.customerPhone}
                onChange={(e) => setForm({ ...form, customerPhone: e.target.value })}
                className="zg-input w-full px-3 py-2 text-[13.5px]"
              />
            </div>
            <div>
              <label className="block text-[12px] font-bold mb-1">City</label>
              <select
                value={form.city}
                onChange={(e) => setForm({ ...form, city: e.target.value })}
                className="zg-input w-full px-3 py-2 text-[13.5px]"
              >
                <option value="Bengaluru">Bengaluru</option>
                <option value="Hyderabad">Hyderabad</option>
                <option value="Mumbai">Mumbai</option>
                <option value="Pune">Pune</option>
              </select>
            </div>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-[12px] font-bold mb-1">Service category</label>
              <select
                value={form.serviceName}
                onChange={(e) => setForm({ ...form, serviceName: e.target.value })}
                className="zg-input w-full px-3 py-2 text-[13.5px]"
              >
                <option value="AC repair">AC repair</option>
                <option value="Electrician">Electrician</option>
                <option value="Plumber">Plumber</option>
                <option value="House cleaner">House cleaner</option>
                <option value="Cook">Cook</option>
              </select>
            </div>
            <div>
              <label className="block text-[12px] font-bold mb-1">Hours (1–12)</label>
              <input
                type="number"
                min={1}
                max={12}
                value={form.hours}
                onChange={(e) => setForm({ ...form, hours: Number(e.target.value) })}
                className="zg-input w-full px-3 py-2 text-[13.5px]"
              />
            </div>
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Service address</label>
            <input
              required
              value={form.address}
              onChange={(e) => setForm({ ...form, address: e.target.value })}
              placeholder="Flat, street, area, pincode"
              className="zg-input w-full px-3 py-2 text-[13.5px]"
            />
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Notes</label>
            <textarea
              rows={2}
              value={form.notes}
              onChange={(e) => setForm({ ...form, notes: e.target.value })}
              className="zg-input w-full px-3 py-2 text-[13.5px]"
            />
          </div>
          <div className="flex justify-end gap-2.5 pt-2">
            <button type="button" onClick={() => setManualOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">
              Cancel
            </button>
            <button type="submit" disabled={createMutation.isPending} className="zg-btn-primary px-5 py-2 text-[13px]">
              Create booking
            </button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
