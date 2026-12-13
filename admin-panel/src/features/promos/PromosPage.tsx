import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { TablePageSkeleton } from '../../components/Skeleton';
import { useToast } from '../../components/ToastProvider';
import { formatInr } from '../../utils/format';

export function PromosPage() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const toast = useToast();

  const [code, setCode] = useState('');
  const [type, setType] = useState<'flat' | 'percent'>('flat');
  const [value, setValue] = useState('200');
  const [appliesTo, setAppliesTo] = useState('All services');
  const [minOrderRupees, setMinOrderRupees] = useState('500');
  const [validUntil, setValidUntil] = useState('31 Dec 2026');
  const [usageLimit, setUsageLimit] = useState('1000');
  const [error, setError] = useState('');

  const { data: promos = [], isLoading } = useQuery({
    queryKey: ['admin-promos', user?.role],
    queryFn: () => adminApi.getPromos(user!.role),
    enabled: Boolean(user),
  });

  const toggleMut = useMutation({
    mutationFn: (c: string) => adminApi.togglePromo(user!.role, user!.name, c),
    onSuccess: (p) => {
      qc.invalidateQueries({ queryKey: ['admin-promos'] });
      toast.info(`Promo ${p.code} ${p.isActive ? 'enabled' : 'disabled'}.`);
    },
  });

  const createMut = useMutation({
    mutationFn: () =>
      adminApi.createPromo(user!.role, user!.name, {
        code,
        type,
        value: Number(value),
        maxCapPaise: type === 'percent' ? 15000 : undefined,
        appliesTo,
        minOrderPaise: Number(minOrderRupees) * 100,
        validUntil,
        usageLimit: Number(usageLimit),
      }),
    onSuccess: (created) => {
      qc.invalidateQueries({ queryKey: ['admin-promos'] });
      setCode('');
      setError('');
      toast.success(`Promo code ${created.code} created.`);
    },
    onError: (err: Error) => setError(err.message),
  });

  if (isLoading && promos.length === 0) {
    return <TablePageSkeleton rows={4} />;
  }

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    createMut.mutate();
  };

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-[24px] font-extrabold">Promo codes</h1>
        <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
          Discounts for customers. Worker earnings are not affected.
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
        {/* Table */}
        <div className="lg:col-span-8 zg-card overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
                <th className="py-3.5 px-4">Code</th>
                <th className="py-3.5 px-4">Discount</th>
                <th className="py-3.5 px-4">Applies to</th>
                <th className="py-3.5 px-4">Rule</th>
                <th className="py-3.5 px-4">Expires</th>
                <th className="py-3.5 px-4">Used</th>
                <th className="py-3.5 px-4">On</th>
              </tr>
            </thead>
            <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
              {promos.map((p) => (
                <tr key={p.code} style={{ borderColor: 'var(--zg-line)' }}>
                  <td className="py-3.5 px-4 font-extrabold">{p.code}</td>
                  <td className="py-3.5 px-4">
                    {p.type === 'flat' ? `₹${p.value} off` : `${p.value}% off, max ₹150`}
                  </td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>{p.appliesTo}</td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>Min {formatInr(p.minOrderPaise)}</td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>{p.validUntil}</td>
                  <td className="py-3.5 px-4">{p.usedCount} / {p.usageLimit.toLocaleString('en-IN')}</td>
                  <td className="py-3.5 px-4">
                    <button
                      type="button"
                      role="switch"
                      aria-checked={p.isActive}
                      aria-label={`Toggle promo ${p.code}`}
                      onClick={() => toggleMut.mutate(p.code)}
                      className="w-11 h-6 rounded-full p-0.5 transition-colors flex items-center"
                      style={{
                        backgroundColor: p.isActive ? '#12A150' : 'var(--zg-line)',
                        justifyContent: p.isActive ? 'flex-end' : 'flex-start',
                      }}
                    >
                      <span className="w-5 h-5 rounded-full bg-white shadow" />
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {/* Create Promo Form */}
        <form onSubmit={handleSubmit} className="lg:col-span-4 zg-card p-5 space-y-3.5">
          <h2 className="text-[15px] font-extrabold">Create promo code</h2>
          <div>
            <label className="block text-[12px] font-bold mb-1">Code</label>
            <input
              required
              value={code}
              onChange={(e) => setCode(e.target.value.toUpperCase())}
              placeholder="e.g. ZERV200"
              className="zg-input w-full px-3 py-2 text-[13.5px] uppercase"
            />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-[12px] font-bold mb-1">Type</label>
              <select value={type} onChange={(e) => setType(e.target.value as 'flat' | 'percent')} className="zg-input w-full px-3 py-2 text-[13.5px]">
                <option value="flat">Flat ₹</option>
                <option value="percent">Percent %</option>
              </select>
            </div>
            <div>
              <label className="block text-[12px] font-bold mb-1">Value</label>
              <input type="number" min={1} required value={value} onChange={(e) => setValue(e.target.value)} className="zg-input w-full px-3 py-2 text-[13.5px]" />
            </div>
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Applies to</label>
            <select value={appliesTo} onChange={(e) => setAppliesTo(e.target.value)} className="zg-input w-full px-3 py-2 text-[13.5px]">
              <option value="All services">All services</option>
              <option value="First booking">First booking</option>
              <option value="New customers">New customers</option>
            </select>
          </div>
          <div>
            <label className="block text-[12px] font-bold mb-1">Minimum order value (₹)</label>
            <input type="number" min={0} required value={minOrderRupees} onChange={(e) => setMinOrderRupees(e.target.value)} className="zg-input w-full px-3 py-2 text-[13.5px]" />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-[12px] font-bold mb-1">Valid until</label>
              <input required value={validUntil} onChange={(e) => setValidUntil(e.target.value)} className="zg-input w-full px-3 py-2 text-[13.5px]" />
            </div>
            <div>
              <label className="block text-[12px] font-bold mb-1">Usage limit</label>
              <input type="number" min={1} required value={usageLimit} onChange={(e) => setUsageLimit(e.target.value)} className="zg-input w-full px-3 py-2 text-[13.5px]" />
            </div>
          </div>
          {error && (
            <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-danger)' }} role="alert">
              {error}
            </p>
          )}
          <button type="submit" className="zg-btn-primary w-full py-2.5 text-[13.5px]">
            Create code
          </button>
        </form>
      </div>
    </div>
  );
}
