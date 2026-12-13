import { useState } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { FilterChips } from '../../components/FilterChips';
import { Modal } from '../../components/Modal';
import { TablePageSkeleton } from '../../components/Skeleton';
import { StatusBadge } from '../../components/StatusBadge';
import { useToast } from '../../components/ToastProvider';
import { getInitials } from '../../utils/format';

export function ReviewsPage() {
  const { user } = useAuth();
  const qc = useQueryClient();
  const toast = useToast();
  const [filter, setFilter] = useState('all');
  const [warnTarget, setWarnTarget] = useState<{ workerId: string; workerName: string } | null>(null);
  const [warnNote, setWarnNote] = useState('');

  const { data: reviews = [], isLoading, isFetching } = useQuery({
    queryKey: ['admin-reviews', user?.role, filter],
    queryFn: () => adminApi.getReviews(user!.role, filter),
    enabled: Boolean(user),
    placeholderData: keepPreviousData,
  });

  const toggleHideMut = useMutation({
    mutationFn: (id: string) => adminApi.toggleReviewVisibility(user!.role, user!.name, id),
    onSuccess: (rev) => {
      qc.invalidateQueries({ queryKey: ['admin-reviews'] });
      toast.info(`Review ${rev.id} is now ${rev.status}. Bayesian rating recomputed.`);
    },
  });

  const warnMut = useMutation({
    mutationFn: ({ workerId, note }: { workerId: string; note: string }) =>
      adminApi.warnWorker(user!.role, user!.name, workerId, note),
    onSuccess: (w) => {
      setWarnTarget(null);
      setWarnNote('');
      toast.success(`Policy warning sent to ${w.name}.`);
    },
  });

  const chips = [
    { key: 'all', label: 'All' },
    { key: 'flagged', label: 'Flagged' },
    { key: 'reported', label: 'Reported by worker' },
    { key: 'low', label: 'Low rating' },
  ];

  const statusTone = (status: string) => {
    if (status === 'published') return 'success';
    if (status === 'flagged') return 'danger';
    if (status === 'reported_by_worker') return 'warning';
    return 'neutral';
  };

  const statusLabel = (status: string) => {
    if (status === 'reported_by_worker') return 'Reported by worker';
    return status.charAt(0).toUpperCase() + status.slice(1);
  };

  if (isLoading && reviews.length === 0) {
    return <TablePageSkeleton rows={5} />;
  }

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-[24px] font-extrabold">Reviews and reports</h1>
        <p className="text-[13.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
          Moderate ratings and handle disputes between customers and workers.
        </p>
      </div>

      <FilterChips options={chips} value={filter} onChange={setFilter} ariaLabel="Review status filter" />

      <div className={`zg-card overflow-x-auto transition-opacity duration-150 ${isFetching ? 'opacity-70' : 'opacity-100'}`}>
        <table className="w-full text-left border-collapse min-w-[820px]">
          <thead>
            <tr className="border-b text-[11px] font-bold uppercase tracking-wider" style={{ borderColor: 'var(--zg-line)', color: 'var(--zg-text-muted)' }}>
              <th className="py-3.5 px-4">Customer</th>
              <th className="py-3.5 px-4">Worker</th>
              <th className="py-3.5 px-4">Rating</th>
              <th className="py-3.5 px-4">Review</th>
              <th className="py-3.5 px-4">Status</th>
              <th className="py-3.5 px-4 text-right">Actions</th>
            </tr>
          </thead>
          <tbody className="divide-y" style={{ borderColor: 'var(--zg-line)' }}>
            {reviews.map((r) => (
              <tr key={r.id} className="zg-row-hover" style={{ borderColor: 'var(--zg-line)' }}>
                <td className="py-3.5 px-4">
                  <div className="flex items-center gap-3">
                    <span className="w-9 h-9 rounded-full flex items-center justify-center text-white text-[12px] font-extrabold shrink-0" style={{ backgroundColor: '#0E2E66' }}>
                      {getInitials(r.customerName)}
                    </span>
                    <div>
                      <p className="font-bold">{r.customerName}</p>
                      <p className="text-[11.5px]" style={{ color: 'var(--zg-text-muted)' }}>Customer · {r.orderId}</p>
                    </div>
                  </div>
                </td>
                <td className="py-3.5 px-4 font-semibold">{r.workerName}</td>
                <td className="py-3.5 px-4 font-extrabold">{r.rating} ★</td>
                <td className="py-3.5 px-4 max-w-md" style={{ color: 'var(--zg-text-secondary)' }}>{r.text}</td>
                <td className="py-3.5 px-4">
                  <StatusBadge label={statusLabel(r.status)} tone={statusTone(r.status)} />
                </td>
                <td className="py-3.5 px-4">
                  <div className="flex items-center justify-end gap-2">
                    <button
                      type="button"
                      onClick={() => toggleHideMut.mutate(r.id)}
                      className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                      style={{ minHeight: 32 }}
                    >
                      {r.status === 'hidden' ? 'Publish' : 'Hide'}
                    </button>
                    <button
                      type="button"
                      onClick={() => setWarnTarget({ workerId: r.workerId, workerName: r.workerName })}
                      className="zg-btn-secondary px-3 py-1.5 text-[12px]"
                      style={{ minHeight: 32 }}
                    >
                      Warn worker
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={Boolean(warnTarget)} onClose={() => setWarnTarget(null)} title={`Warn ${warnTarget?.workerName}`} subtitle="Sends a quality/policy notice and records it on the worker audit trail.">
        <div className="space-y-3">
          <textarea
            rows={3}
            value={warnNote}
            onChange={(e) => setWarnNote(e.target.value)}
            placeholder="Policy warning note..."
            className="zg-input w-full px-3 py-2 text-[13.5px]"
          />
          <div className="flex justify-end gap-2">
            <button type="button" onClick={() => setWarnTarget(null)} className="zg-btn-secondary px-4 py-2 text-[13px]">Cancel</button>
            <button
              type="button"
              disabled={!warnNote.trim()}
              onClick={() => warnTarget && warnMut.mutate({ workerId: warnTarget.workerId, note: warnNote })}
              className="zg-btn-primary px-4 py-2 text-[13px]"
            >
              Send warning
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
