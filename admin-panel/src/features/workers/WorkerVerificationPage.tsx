import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Link, useParams } from 'react-router-dom';
import { CheckCircle2, FileText, Lock, MessageSquare, ZoomIn } from 'lucide-react';
import { adminApi } from '../../api/adminApi';
import { useAuth } from '../../auth/AuthProvider';
import { Modal } from '../../components/Modal';
import { kycTone, StatusBadge } from '../../components/StatusBadge';
import type { KycChecklist } from '../../types/admin';
import { formatInr } from '../../utils/format';

const CHECKLIST_LABELS: { key: keyof KycChecklist; label: string }[] = [
  { key: 'aadhaarReadable', label: 'Aadhaar front and back readable' },
  { key: 'nameMatches', label: 'Name matches profile' },
  { key: 'photoMatches', label: 'Photo matches Aadhaar' },
  { key: 'backgroundClear', label: 'Background check clear' },
  { key: 'bankVerified', label: 'Bank account verified' },
];

export function WorkerVerificationPage() {
  const { id = '' } = useParams();
  const { user, can } = useAuth();
  const qc = useQueryClient();

  const [checklist, setChecklist] = useState<KycChecklist>({
    aadhaarReadable: false,
    nameMatches: false,
    photoMatches: false,
    backgroundClear: false,
    bankVerified: false,
  });
  const [reason, setReason] = useState('');
  const [zoomSide, setZoomSide] = useState<'front' | 'back' | null>(null);
  const [notice, setNotice] = useState('');

  const { data, isLoading } = useQuery({
    queryKey: ['admin-worker', id, user?.role],
    queryFn: () => adminApi.getWorkerById(user!.role, id),
    enabled: Boolean(user && id),
  });

  useEffect(() => {
    if (data?.worker.checklist) {
      setChecklist(data.worker.checklist);
    }
  }, [data]);

  const decideMut = useMutation({
    mutationFn: (decision: 'approve' | 'reupload' | 'reject') =>
      adminApi.decideWorkerKyc(user!.role, user!.name, id, decision, checklist, reason),
    onSuccess: (_res, decision) => {
      qc.invalidateQueries({ queryKey: ['admin-worker', id] });
      qc.invalidateQueries({ queryKey: ['admin-workers'] });
      qc.invalidateQueries({ queryKey: ['admin-dashboard'] });
      setNotice(
        decision === 'approve'
          ? 'Worker approved and set live with ID Verified & Background Checked badges.'
          : decision === 'reupload'
          ? 'Re-upload requested; KYC step reopened in Partner app.'
          : 'Application rejected; worker may re-apply after 7 days.'
      );
    },
    onError: (err: Error) => {
      setNotice(err.message);
    },
  });

  if (isLoading || !data) {
    return <div className="p-8 text-[14px]" style={{ color: 'var(--zg-text-secondary)' }}>Loading worker verification...</div>;
  }

  const { worker, lockedByOther } = data;
  const allChecked = Object.values(checklist).every(Boolean);

  return (
    <div className="space-y-5">
      <div>
        <div className="text-[12.5px] mb-1" style={{ color: 'var(--zg-text-muted)' }}>
          <Link to="/workers" className="hover:underline">Workers</Link> / {worker.name}
        </div>
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <h1 className="text-[24px] font-extrabold">Verify: {worker.name}</h1>
            <div className="flex flex-wrap items-center gap-2.5 mt-1 text-[13px]" style={{ color: 'var(--zg-text-secondary)' }}>
              <span>{worker.primarySkill} · {worker.city} · Applied {worker.appliedLabel}</span>
              <StatusBadge label={worker.kycBadgeLabel} tone={kycTone(worker.kycBadgeLabel)} />
            </div>
          </div>
          <button
            type="button"
            onClick={() => setNotice(`Opened direct message thread with ${worker.name}.`)}
            className="zg-btn-secondary px-4 py-2 text-[13px] inline-flex items-center gap-2"
          >
            <MessageSquare className="w-4 h-4" />
            Message worker
          </button>
        </div>
      </div>

      {lockedByOther && (
        <div className="zg-card px-4 py-3 text-[13px] font-bold flex items-center gap-2" style={{ borderColor: 'var(--zg-warning)', color: 'var(--zg-warning)' }}>
          <Lock className="w-4 h-4" />
          <span>Currently under review by {lockedByOther}. Actions are locked to prevent conflicts.</span>
        </div>
      )}

      {notice && (
        <div className="zg-card px-4 py-3 text-[13px] font-semibold flex items-center justify-between" style={{ borderColor: 'var(--zg-info)', color: 'var(--zg-info)' }}>
          <span>{notice}</span>
          <button type="button" onClick={() => setNotice('')} className="underline text-[12px]">Dismiss</button>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        {/* Left: Aadhaar Docs + Profile Details */}
        <div className="lg:col-span-7 space-y-5">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            {(['front', 'back'] as const).map((side) => (
              <div key={side} className="zg-card p-4 space-y-3">
                <p className="text-[12.5px] font-extrabold capitalize">Aadhaar · {side}</p>
                <div
                  className="h-44 rounded-xl border flex flex-col items-center justify-center gap-2 relative overflow-hidden"
                  style={{ backgroundColor: 'var(--zg-surface-muted)', borderColor: 'var(--zg-line)' }}
                >
                  <FileText className="w-7 h-7" style={{ color: 'var(--zg-text-muted)' }} />
                  <span className="text-[12.5px] font-semibold" style={{ color: 'var(--zg-text-secondary)' }}>
                    Aadhaar document preview
                  </span>
                  <span className="text-[10px] uppercase tracking-widest opacity-50">
                    CONFIDENTIAL · ZERVGO AUDIT
                  </span>
                </div>
                <div className="flex items-center justify-between text-[12px]">
                  <span className="font-mono" style={{ color: 'var(--zg-text-muted)' }}>
                    XXXX XXXX {worker.aadhaarLast4}
                  </span>
                  <button
                    type="button"
                    onClick={() => setZoomSide(side)}
                    className="font-bold inline-flex items-center gap-1"
                    style={{ color: 'var(--zg-red-accent)' }}
                  >
                    <ZoomIn className="w-3.5 h-3.5" /> Zoom
                  </button>
                </div>
              </div>
            ))}
          </div>

          <section className="zg-card p-5 space-y-3">
            <h2 className="text-[15px] font-extrabold">Profile details</h2>
            <dl className="divide-y text-[13px]" style={{ borderColor: 'var(--zg-line)' }}>
              {[
                ['Categories', worker.categories.join(', ')],
                ['Experience', `${worker.experienceYears} years`],
                [
                  'Pricing',
                  `${formatInr(worker.hourlyPaise)}/hr · ${formatInr(worker.halfDayPaise)} half day · ${formatInr(worker.dailyPaise)}/day · ${formatInr(worker.weeklyPaise)}/week`,
                ],
                ['Contract types', worker.contractTypes.map((c) => c.replace('_', ' ')).join(', ')],
                ['Service area', `${worker.area}, ${worker.radiusKm} km radius`],
                ['Availability', worker.workingDays],
                ['Preferences', worker.preferences.join(', ')],
                ['Background check API', worker.backgroundCheckResult.toUpperCase()],
              ].map(([k, v]) => (
                <div key={k} className="py-2.5 flex justify-between gap-4" style={{ borderColor: 'var(--zg-line)' }}>
                  <dt style={{ color: 'var(--zg-text-muted)' }}>{k}</dt>
                  <dd className="font-bold text-right">{v}</dd>
                </div>
              ))}
            </dl>
          </section>
        </div>

        {/* Right: Completeness, Checklist, Decision, Audit */}
        <div className="lg:col-span-5 space-y-4">
          <section className="zg-card p-4 flex items-center gap-4">
            <span className="text-[28px] font-extrabold" style={{ color: 'var(--zg-success)' }}>
              {worker.completeness}%
            </span>
            <div>
              <p className="text-[14px] font-extrabold">Profile complete</p>
              <p className="text-[12px]" style={{ color: 'var(--zg-text-muted)' }}>
                Eligible for first job after approval
              </p>
            </div>
          </section>

          <section className="zg-card p-5 space-y-3">
            <h2 className="text-[14px] font-extrabold">Verification checklist</h2>
            <div className="space-y-2.5">
              {CHECKLIST_LABELS.map((item) => (
                <label key={item.key} className="flex items-center gap-3 cursor-pointer text-[13.5px] font-medium">
                  <input
                    type="checkbox"
                    checked={checklist[item.key]}
                    disabled={!can('workers_verify')}
                    onChange={(e) => setChecklist((prev) => ({ ...prev, [item.key]: e.target.checked }))}
                    className="w-4 h-4 accent-[#12A150]"
                  />
                  <span>{item.label}</span>
                </label>
              ))}
            </div>
          </section>

          {can('workers_verify') && (
            <section className="zg-card p-5 space-y-3">
              <h2 className="text-[14px] font-extrabold">Decision</h2>
              <button
                type="button"
                disabled={!allChecked || Boolean(lockedByOther) || decideMut.isPending}
                onClick={() => decideMut.mutate('approve')}
                className="w-full py-3 rounded-xl font-extrabold text-[13.5px] text-white inline-flex items-center justify-center gap-2 transition-opacity disabled:opacity-45"
                style={{ backgroundColor: '#12A150' }}
              >
                <CheckCircle2 className="w-4 h-4" />
                Approve and go live
              </button>
              <button
                type="button"
                disabled={Boolean(lockedByOther) || decideMut.isPending}
                onClick={() => decideMut.mutate('reupload')}
                className="zg-btn-secondary w-full py-2.5 text-[13.5px]"
              >
                Request re-upload
              </button>
              <button
                type="button"
                disabled={Boolean(lockedByOther) || decideMut.isPending}
                onClick={() => decideMut.mutate('reject')}
                className="zg-btn-destructive w-full py-2.5 text-[13.5px]"
              >
                Reject
              </button>
              <textarea
                rows={2}
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                placeholder="Reason or note to worker (required for reject or re-upload)"
                className="zg-input w-full px-3 py-2 text-[12.5px]"
              />
            </section>
          )}

          <section className="zg-card p-5 space-y-2.5">
            <h2 className="text-[14px] font-extrabold">Audit log</h2>
            <ul className="space-y-1.5 text-[12.5px]" style={{ color: 'var(--zg-text-secondary)' }}>
              {worker.auditTrail.map((entry, idx) => (
                <li key={idx}>
                  <span className="font-semibold">{entry.at}</span> · {entry.summary}
                </li>
              ))}
            </ul>
          </section>
        </div>
      </div>

      {/* Document Zoom Modal */}
      <Modal
        open={Boolean(zoomSide)}
        onClose={() => setZoomSide(null)}
        title={`Aadhaar (${zoomSide}) — ${worker.name}`}
        subtitle={`Signed expiring URL · Watermarked access logged for ${user?.email}`}
      >
        <div
          className="h-64 rounded-2xl border flex flex-col items-center justify-center gap-2"
          style={{ backgroundColor: 'var(--zg-surface-muted)', borderColor: 'var(--zg-line)' }}
        >
          <FileText className="w-10 h-10" style={{ color: 'var(--zg-red)' }} />
          <p className="text-[14px] font-bold">High-resolution Aadhaar {zoomSide} preview</p>
          <p className="font-mono text-[13px]" style={{ color: 'var(--zg-text-muted)' }}>
            Masked ID: XXXX XXXX {worker.aadhaarLast4}
          </p>
          <p className="text-[11px]" style={{ color: 'var(--zg-text-muted)' }}>
            Viewer: {user?.name} ({user?.role}) · Non-bulk access
          </p>
        </div>
      </Modal>
    </div>
  );
}
