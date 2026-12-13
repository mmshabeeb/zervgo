import React from 'react';

export type BadgeTone = 'success' | 'warning' | 'danger' | 'info' | 'neutral';

const TONE_STYLES: Record<BadgeTone, React.CSSProperties> = {
  success: {
    backgroundColor: 'var(--zg-success-bg)',
    color: 'var(--zg-success)',
  },
  warning: {
    backgroundColor: 'var(--zg-warning-bg)',
    color: 'var(--zg-warning)',
  },
  danger: {
    backgroundColor: 'var(--zg-danger-bg)',
    color: 'var(--zg-danger)',
  },
  info: {
    backgroundColor: 'var(--zg-info-bg)',
    color: 'var(--zg-info)',
  },
  neutral: {
    backgroundColor: 'var(--zg-surface-muted)',
    color: 'var(--zg-text-secondary)',
    border: '1px solid var(--zg-line)',
  },
};

export function StatusBadge({ label, tone }: { label: string; tone: BadgeTone }) {
  return (
    <span
      className="inline-flex items-center px-2.5 py-1 text-[11.5px] font-bold rounded-full whitespace-nowrap"
      style={TONE_STYLES[tone]}
    >
      {label}
    </span>
  );
}

export function orderTone(bucket: string): BadgeTone {
  switch (bucket) {
    case 'completed':
      return 'success';
    case 'pending_assignment':
      return 'warning';
    case 'cancelled':
      return 'danger';
    case 'in_progress':
      return 'info';
    default:
      return 'neutral';
  }
}

export function orderBucketLabel(bucket: string): string {
  switch (bucket) {
    case 'completed':
      return 'Completed';
    case 'pending_assignment':
      return 'Pending assignment';
    case 'cancelled':
      return 'Cancelled';
    case 'in_progress':
      return 'In progress';
    default:
      return bucket;
  }
}

export function kycTone(label: string): BadgeTone {
  switch (label) {
    case 'Approved':
      return 'success';
    case 'Pending':
    case 'Re-upload':
      return 'warning';
    case 'Rejected':
    case 'Suspended':
      return 'danger';
    default:
      return 'neutral';
  }
}
