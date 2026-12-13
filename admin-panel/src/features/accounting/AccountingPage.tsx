import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Bar, BarChart, Cell, ResponsiveContainer, Tooltip, XAxis } from 'recharts';
import { Download, Play } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { StatusBadge } from '../../components/StatusBadge';
import { exportRowsToCsv, formatInr } from '../../utils/format';

export function AccountingPage() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const [notice, setNotice] = useState('');

  const { data } = useQuery({
    queryKey: ['admin-accounting', user?.role],
    queryFn: () => adminApi.getAccounting(user!.role),
    enabled: Boolean(user),
  });

  const runPayoutMut = useMutation({
    mutationFn: (id: string) => adminApi.runWeeklyPayout(user!.role, user!.name, id),
    onSuccess: (batch) => {
      qc.invalidateQueries({ queryKey: ['admin-accounting'] });
      setNotice(`Weekly payout batch (${batch.dateLabel}) processed and marked Paid.`);
    },
  });

  if (!data) {
    return <div className="p-8 text-[14px]">Loading accounting...</div>;
  }

  const scheduledBatch = data.payouts.find((p) => p.status === 'scheduled');

  const handleExport = () => {
    exportRowsToCsv(
      'zervgo-accounting-payouts.csv',
      ['Payout Date', 'Workers', 'Amount (INR)', 'Status'],
      data.payouts.map((p) => [p.dateLabel, p.workersCount, formatInr(p.amountPaise), p.status])
    );
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-extrabold">Accounting</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Bookings, payouts, refunds and reconciliation.
          </p>
        </div>
        <div className="flex items-center gap-2.5">
          <button type="button" onClick={handleExport} className="zg-btn-secondary px-4 py-2 text-[13px] inline-flex items-center gap-2">
            <Download className="w-4 h-4" /> Export report
          </button>
          <button
            type="button"
            disabled={!scheduledBatch || runPayoutMut.isPending}
            onClick={() => scheduledBatch && runPayoutMut.mutate(scheduledBatch.id)}
            className="zg-btn-primary px-4 py-2 text-[13px] inline-flex items-center gap-2"
          >
            <Play className="w-4 h-4" /> Run weekly payout
          </button>
        </div>
      </div>

      {notice && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-success)', color: 'var(--zg-success)' }}>
          <span>{notice}</span>
          <button type="button" onClick={() => setNotice('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      {/* KPI Card */}
      <section className="zg-card p-5">
        <div className="flex items-center justify-between mb-4">
          <h2 className="text-[14px] font-extrabold">This month</h2>
          <span className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>Dec 2026</span>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 divide-y sm:divide-y-0 sm:divide-x" style={{ borderColor: 'var(--zg-line)' }}>
          <div className="px-4 py-2">
            <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>Gross bookings</p>
            <p className="text-[24px] font-extrabold mt-1.5">{formatInr(data.summary.grossBookingsPaise)}</p>
          </div>
          <div className="px-4 py-2" style={{ borderColor: 'var(--zg-line)' }}>
            <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>Customer service fees</p>
            <p className="text-[24px] font-extrabold mt-1.5">{formatInr(data.summary.customerServiceFeesPaise)}</p>
          </div>
          <div className="px-4 py-2" style={{ borderColor: 'var(--zg-line)' }}>
            <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>Paid to workers (100%)</p>
            <p className="text-[24px] font-extrabold mt-1.5">{formatInr(data.summary.paidToWorkersPaise)}</p>
            <p className="text-[11px]" style={{ color: 'var(--zg-text-muted)' }}>0% commission</p>
          </div>
          <div className="px-4 py-2" style={{ borderColor: 'var(--zg-line)' }}>
            <p className="text-[12px] font-semibold" style={{ color: 'var(--zg-text-muted)' }}>Refunds</p>
            <p className="text-[24px] font-extrabold mt-1.5">{formatInr(data.summary.refundsPaise)}</p>
          </div>
        </div>
      </section>

      {/* Chart + Payment gateways */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <section className="zg-card p-5 lg:col-span-7">
          <h2 className="text-[14px] font-extrabold mb-4">Gross bookings by month</h2>
          <div className="h-56">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={data.monthlySeries}>
                <XAxis dataKey="month" axisLine={false} tickLine={false} tick={{ fill: '#7D8CA3', fontSize: 12 }} />
                <Tooltip formatter={(val: number) => `₹${val.toLocaleString('en-IN')}`} />
                <Bar dataKey="amount" radius={[10, 10, 0, 0]}>
                  {data.monthlySeries.map((entry, idx) => (
                    <Cell key={entry.month} fill={idx === data.monthlySeries.length - 1 ? '#E8212A' : '#58677E'} />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </section>

        <section className="zg-card p-5 lg:col-span-5 space-y-3">
          <h2 className="text-[14px] font-extrabold">Payment gateways</h2>
          <div className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
            {data.gateways.map((g) => (
              <div key={g.name} className="py-3 flex items-center justify-between text-[13.5px]" style={{ borderColor: 'var(--zg-line)' }}>
                <span style={{ color: 'var(--zg-text-secondary)' }}>{g.name}</span>
                <StatusBadge label={g.status} tone={g.status === 'Operational' ? 'success' : 'info'} />
              </div>
            ))}
            <div className="py-3 flex items-center justify-between text-[13.5px]" style={{ borderColor: 'var(--zg-line)' }}>
              <span style={{ color: 'var(--zg-text-secondary)' }}>Failed payments (24h)</span>
              <span className="font-extrabold">{data.failedPayments24h}</span>
            </div>
          </div>
        </section>
      </div>

      {/* Weekly payouts */}
      <section className="zg-card overflow-x-auto">
        <div className="px-5 py-4 border-b" style={{ borderColor: 'var(--zg-line)' }}>
          <h2 className="text-[14px] font-extrabold">Weekly worker payouts</h2>
        </div>
        <table className="w-full text-left border-collapse">
          <thead>
            <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
              <th className="py-3.5 px-5">Payout date</th>
              <th className="py-3.5 px-5">Workers</th>
              <th className="py-3.5 px-5">Amount</th>
              <th className="py-3.5 px-5">Status</th>
              <th className="py-3.5 px-5 text-right">Action</th>
            </tr>
          </thead>
          <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
            {data.payouts.map((p) => (
              <tr key={p.id} style={{ borderColor: 'var(--zg-line)' }}>
                <td className="py-3.5 px-5 font-bold">{p.dateLabel}</td>
                <td className="py-3.5 px-5" style={{ color: 'var(--zg-text-secondary)' }}>{p.workersCount} workers</td>
                <td className="py-3.5 px-5 font-extrabold">{formatInr(p.amountPaise)}</td>
                <td className="py-3.5 px-5">
                  <StatusBadge
                    label={p.status.charAt(0).toUpperCase() + p.status.slice(1)}
                    tone={p.status === 'paid' ? 'success' : p.status === 'failed' ? 'danger' : 'info'}
                  />
                </td>
                <td className="py-3.5 px-5 text-right">
                  {p.status === 'scheduled' ? (
                    <button
                      type="button"
                      onClick={() => runPayoutMut.mutate(p.id)}
                      className="zg-btn-primary px-3.5 py-1.5 text-[12px]"
                      style={{ minHeight: 32 }}
                    >
                      Run batch
                    </button>
                  ) : (
                    <span className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>Reconciled</span>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </section>
    </div>
  );
}
