import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useSearchParams } from 'react-router-dom';
import { Download, Sparkles, UserPlus } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { Modal } from '../../components/Modal';
import { kycTone, StatusBadge } from '../../components/StatusBadge';
import { exportRowsToCsv, getInitials } from '../../utils/format';

export function WorkersPage() {
  const { user, can } = useAuth();
  const qc = useQueryClient();
  const [searchParams, setSearchParams] = useSearchParams();

  const bucket = searchParams.get('status') ?? 'all';
  const category = searchParams.get('category') ?? 'all';
  const city = searchParams.get('city') ?? 'all';
  const q = searchParams.get('q') ?? '';

  const [inviteOpen, setInviteOpen] = useState(false);
  const [invitePhone, setInvitePhone] = useState('+91 ');
  const [suspendTarget, setSuspendTarget] = useState<{ id: string; name: string } | null>(null);
  const [suspendReason, setSuspendReason] = useState('');
  const [banner, setBanner] = useState('');

  const { data, isLoading } = useQuery({
    queryKey: ['admin-workers', user?.role, bucket, category, city, q],
    queryFn: () => adminApi.getWorkers(user!.role, { bucket, category, city, q }),
    enabled: Boolean(user),
  });

  const suspendMut = useMutation({
    mutationFn: ({ id, reason }: { id: string; reason?: string }) =>
      adminApi.toggleWorkerSuspend(user!.role, user!.name, id, reason),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-workers'] });
      qc.invalidateQueries({ queryKey: ['admin-dashboard'] });
      setSuspendTarget(null);
      setSuspendReason('');
      setBanner('Worker status updated and audited.');
    },
  });

  const featureMut = useMutation({
    mutationFn: (id: string) => adminApi.toggleWorkerFeatured(user!.role, user!.name, id),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-workers'] });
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
      'zervgo-workers.csv',
      ['Name', 'Phone', 'Categories', 'City', 'Rating', 'Jobs', 'Completeness %', 'KYC Status'],
      data.items.map((w) => [
        w.name,
        w.phone,
        w.categories.join('; '),
        w.city,
        w.rating ?? '—',
        w.jobsCompleted,
        w.completeness,
        w.kycBadgeLabel,
      ])
    );
  };

  const handleInvite = (e: React.FormEvent) => {
    e.preventDefault();
    setInviteOpen(false);
    setBanner(`Onboarding SMS link sent to ${invitePhone}.`);
    setInvitePhone('+91 ');
  };

  const chips = [
    { key: 'all', label: `All ${data?.counts.all ?? 0}` },
    { key: 'pending', label: `Pending verification ${data?.counts.pending ?? 0}` },
    { key: 'approved', label: `Approved ${data?.counts.approved ?? 0}` },
    { key: 'incomplete', label: `Incomplete ${data?.counts.incomplete ?? 0}` },
    { key: 'suspended', label: `Suspended ${data?.counts.suspended ?? 0}` },
  ];

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-extrabold">Workers</h1>
          <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
            Review applications, KYC and profile completeness before workers can take jobs.
          </p>
        </div>
        <div className="flex items-center gap-3">
          <button type="button" onClick={handleExport} className="zg-btn-secondary px-4 py-2 text-[13px] inline-flex items-center gap-2">
            <Download className="w-4 h-4" />
            Export
          </button>
          {can('workers_verify') && (
            <button type="button" onClick={() => setInviteOpen(true)} className="zg-btn-primary px-4 py-2 text-[13px] inline-flex items-center gap-2">
              <UserPlus className="w-4 h-4" />
              Invite worker
            </button>
          )}
        </div>
      </div>

      {banner && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-success)', color: 'var(--zg-success)' }}>
          <span>{banner}</span>
          <button type="button" onClick={() => setBanner('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      {/* Chips & Filters */}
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

        <div className="flex items-center gap-2.5">
          <select
            aria-label="Filter workers by category"
            value={category}
            onChange={(e) => updateParam('category', e.target.value)}
            className="zg-input px-3 py-2 text-[12.5px] font-semibold"
          >
            <option value="all">Category: All</option>
            <option value="AC repair">AC repair</option>
            <option value="Electrician">Electrician</option>
            <option value="Plumber">Plumber</option>
            <option value="Cook">Cook</option>
            <option value="Driver">Driver</option>
            <option value="House cleaner">House cleaner</option>
            <option value="Beautician">Beautician</option>
          </select>
          <select
            aria-label="Filter workers by city"
            value={city}
            onChange={(e) => updateParam('city', e.target.value)}
            className="zg-input px-3 py-2 text-[12.5px] font-semibold"
          >
            <option value="all">City: All</option>
            <option value="Bengaluru">Bengaluru</option>
            <option value="Hyderabad">Hyderabad</option>
            <option value="Mumbai">Mumbai</option>
            <option value="Pune">Pune</option>
            <option value="Delhi NCR">Delhi NCR</option>
          </select>
        </div>
      </div>

      {/* Table */}
      <div className="zg-card overflow-x-auto">
        {isLoading ? (
          <div className="p-8 text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>Loading workers...</div>
        ) : (
          <table className="w-full text-left border-collapse min-w-[900px]">
            <thead>
              <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
                <th className="py-3.5 px-4">Worker</th>
                <th className="py-3.5 px-4">Categories</th>
                <th className="py-3.5 px-4">City</th>
                <th className="py-3.5 px-4">Rating</th>
                <th className="py-3.5 px-4">Jobs</th>
                <th className="py-3.5 px-4">Profile</th>
                <th className="py-3.5 px-4">KYC Status</th>
                <th className="py-3.5 px-4 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
              {data?.items.map((w) => (
                <tr key={w.id} className="hover:bg-black/[0.02] dark:hover:bg-white/[0.02]" style={{ borderColor: 'var(--zg-line)' }}>
                  <td className="py-3.5 px-4">
                    <div className="flex items-center gap-3">
                      <span className="w-9 h-9 rounded-full flex items-center justify-center text-white text-[12px] font-extrabold shrink-0" style={{ backgroundColor: '#0E2E66' }}>
                        {getInitials(w.name)}
                      </span>
                      <div>
                        <p className="font-bold flex items-center gap-1.5">
                          <span>{w.name}</span>
                          {w.isFeatured && (
                            <span className="text-[10px] font-extrabold px-1.5 py-0.5 rounded bg-amber-500/20 text-amber-500">
                              FEATURED
                            </span>
                          )}
                        </p>
                        <p className="text-[11.5px]" style={{ color: 'var(--zg-text-muted)' }}>
                          {w.phone}
                        </p>
                      </div>
                    </div>
                  </td>
                  <td className="py-3.5 px-4" style={{ color: 'var(--zg-text-secondary)' }}>
                    {w.categories.join(', ')}
                  </td>
                  <td className="py-3.5 px-4">{w.city}</td>
                  <td className="py-3.5 px-4 font-bold">{w.rating ?? '—'}</td>
                  <td className="py-3.5 px-4">{w.jobsCompleted}</td>
                  <td className="py-3.5 px-4">
                    <div className="flex items-center gap-2">
                      <div className="w-16 h-1.5 rounded-full overflow-hidden" style={{ backgroundColor: 'var(--zg-line)' }}>
                        <div
                          className="h-full rounded-full"
                          style={{
                            width: `${w.completeness}%`,
                            backgroundColor: w.completeness === 100 ? 'var(--zg-success)' : 'var(--zg-red)',
                          }}
                        />
                      </div>
                      <span className="text-[12px] font-semibold">{w.completeness}%</span>
                    </div>
                  </td>
                  <td className="py-3.5 px-4">
                    <StatusBadge label={w.kycBadgeLabel} tone={kycTone(w.kycBadgeLabel)} />
                  </td>
                  <td className="py-3.5 px-4">
                    <div className="flex items-center justify-end gap-2">
                      {can('workers_verify') && w.verificationStatus === 'approved' && (
                        <button
                          type="button"
                          onClick={() => featureMut.mutate(w.id)}
                          title={w.isFeatured ? 'Remove featured flag' : 'Mark as featured'}
                          className="zg-btn-secondary px-2.5 py-1.5 text-[12px]"
                          style={{ minHeight: 32, color: w.isFeatured ? 'var(--zg-warning)' : 'var(--zg-text-muted)' }}
                        >
                          <Sparkles className="w-3.5 h-3.5" />
                        </button>
                      )}
                      {w.kycBadgeLabel === 'Pending' ? (
                        <Link
                          to={`/workers/${w.id}/review`}
                          className="zg-btn-primary px-3.5 py-1.5 text-[12px] inline-flex items-center"
                          style={{ minHeight: 32 }}
                        >
                          Review
                        </Link>
                      ) : w.verificationStatus === 'approved' && can('workers_verify') ? (
                        <button
                          type="button"
                          onClick={() => setSuspendTarget({ id: w.id, name: w.name })}
                          className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                          style={{ minHeight: 32 }}
                        >
                          Suspend
                        </button>
                      ) : w.verificationStatus === 'suspended' && can('workers_verify') ? (
                        <button
                          type="button"
                          onClick={() => suspendMut.mutate({ id: w.id })}
                          className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                          style={{ minHeight: 32 }}
                        >
                          Reinstate
                        </button>
                      ) : (
                        <Link
                          to={`/workers/${w.id}/review`}
                          className="zg-btn-secondary px-3 py-1.5 text-[12px] inline-flex items-center"
                          style={{ minHeight: 32 }}
                        >
                          View
                        </Link>
                      )}
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>

      {/* Invite Worker Modal */}
      <Modal open={inviteOpen} onClose={() => setInviteOpen(false)} title="Invite worker" subtitle="Send an SMS onboarding link for the ZervGo Partner app.">
        <form onSubmit={handleInvite} className="space-y-4">
          <div>
            <label className="block text-[12px] font-bold mb-1">Mobile number (+91)</label>
            <input required value={invitePhone} onChange={(e) => setInvitePhone(e.target.value)} className="zg-input w-full px-3.5 py-2.5 text-[14px]" />
          </div>
          <div className="flex justify-end gap-2">
            <button type="button" onClick={() => setInviteOpen(false)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button type="submit" className="zg-btn-primary px-4 py-2 text-[13px]">Send invite SMS</button>
          </div>
        </form>
      </Modal>

      {/* Suspend Worker Modal */}
      <Modal
        open={Boolean(suspendTarget)}
        onClose={() => setSuspendTarget(null)}
        title={`Suspend ${suspendTarget?.name}`}
        subtitle="Partner is immediately taken offline and open jobs are flagged for reassignment (BR-ADM-04)."
      >
        <div className="space-y-3">
          <div>
            <label className="block text-[12px] font-bold mb-1">Reason (required)</label>
            <input
              value={suspendReason}
              onChange={(e) => setSuspendReason(e.target.value)}
              placeholder="e.g. 3 cancellations in 30 days"
              className="zg-input w-full px-3 py-2 text-[13.5px]"
            />
          </div>
          <div className="flex justify-end gap-2 pt-2">
            <button type="button" onClick={() => setSuspendTarget(null)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button
              type="button"
              disabled={!suspendReason.trim()}
              onClick={() => suspendTarget && suspendMut.mutate({ id: suspendTarget.id, reason: suspendReason })}
              className="zg-btn-destructive px-4 py-2 text-[13px]"
            >
              Confirm suspend
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
