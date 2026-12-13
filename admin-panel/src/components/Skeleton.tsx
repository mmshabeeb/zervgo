export function Skeleton({ className = '' }: { className?: string }) {
  return <div className={`zg-skeleton ${className}`} aria-hidden="true" />;
}

export function DashboardSkeleton() {
  return (
    <div className="space-y-6 zg-fade-in" role="status" aria-label="Loading dashboard">
      {/* Hero Banner Skeleton */}
      <div className="rounded-[18px] p-6 sm:p-7 border" style={{ borderColor: 'var(--zg-line)', backgroundColor: 'var(--zg-surface)' }}>
        <div className="flex items-center gap-5">
          <Skeleton className="w-16 h-16 rounded-2xl shrink-0" />
          <div className="space-y-2.5 flex-1">
            <Skeleton className="h-3 w-36" />
            <Skeleton className="h-7 w-64" />
            <Skeleton className="h-4 w-80 max-w-full" />
            <Skeleton className="h-8 w-56 rounded-full" />
          </div>
        </div>
      </div>

      {/* Workforce Skeleton */}
      <div className="zg-card p-5 space-y-4">
        <div className="flex justify-between">
          <Skeleton className="h-4 w-28" />
          <Skeleton className="h-3 w-40" />
        </div>
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
          {[0, 1, 2, 3].map((i) => (
            <div key={i} className="space-y-2.5 px-2">
              <Skeleton className="h-3.5 w-24" />
              <Skeleton className="h-8 w-16" />
            </div>
          ))}
        </div>
      </div>

      {/* Customers + Jobs Skeleton */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <div className="zg-card p-5 lg:col-span-5 space-y-4">
          <Skeleton className="h-4 w-24" />
          <div className="grid grid-cols-2 gap-4">
            {[0, 1].map((i) => (
              <div key={i} className="space-y-2">
                <Skeleton className="h-3.5 w-24" />
                <Skeleton className="h-8 w-14" />
              </div>
            ))}
          </div>
        </div>
        <div className="zg-card p-5 lg:col-span-7 space-y-4">
          <Skeleton className="h-4 w-28" />
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
            {[0, 1, 2, 3].map((i) => (
              <div key={i} className="space-y-2">
                <Skeleton className="h-3.5 w-20" />
                <Skeleton className="h-8 w-12" />
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* Bottom 2 columns Skeleton */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-5">
        {[0, 1].map((col) => (
          <div key={col} className="zg-card p-5 space-y-4">
            <div className="flex justify-between">
              <Skeleton className="h-4 w-44" />
              <Skeleton className="h-3.5 w-14" />
            </div>
            {[0, 1, 2, 3, 4].map((row) => (
              <div key={row} className="flex items-center justify-between gap-3 py-1.5">
                <div className="flex items-center gap-3">
                  <Skeleton className="w-9 h-9 rounded-full shrink-0" />
                  <div className="space-y-1.5">
                    <Skeleton className="h-3.5 w-32" />
                    <Skeleton className="h-3 w-24" />
                  </div>
                </div>
                <Skeleton className="h-7 w-20 rounded-full" />
              </div>
            ))}
          </div>
        ))}
      </div>
    </div>
  );
}

export function TablePageSkeleton({ rows = 6, withSummary = false }: { rows?: number; withSummary?: boolean }) {
  return (
    <div className="space-y-5 zg-fade-in" role="status" aria-label="Loading data">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div className="space-y-2">
          <Skeleton className="h-7 w-40" />
          <Skeleton className="h-4 w-72 max-w-full" />
        </div>
        <div className="flex gap-2.5">
          <Skeleton className="h-11 w-28 rounded-xl" />
          <Skeleton className="h-11 w-36 rounded-xl" />
        </div>
      </div>

      {withSummary && (
        <div className="zg-card p-5 grid grid-cols-2 lg:grid-cols-4 gap-4">
          {[0, 1, 2, 3].map((i) => (
            <div key={i} className="space-y-2">
              <Skeleton className="h-3.5 w-24" />
              <Skeleton className="h-7 w-16" />
            </div>
          ))}
        </div>
      )}

      <div className="flex flex-wrap gap-2">
        {[0, 1, 2, 3, 4].map((i) => (
          <Skeleton key={i} className="h-9 w-28 rounded-full" />
        ))}
      </div>

      <div className="zg-card p-4 space-y-3">
        <div className="grid grid-cols-6 gap-4 pb-3 border-b" style={{ borderColor: 'var(--zg-line)' }}>
          {[0, 1, 2, 3, 4, 5].map((c) => (
            <Skeleton key={c} className="h-3.5 w-20" />
          ))}
        </div>
        {Array.from({ length: rows }).map((_, r) => (
          <div key={r} className="grid grid-cols-6 gap-4 py-2.5 items-center">
            <Skeleton className="h-4 w-24" />
            <Skeleton className="h-4 w-28" />
            <Skeleton className="h-4 w-20" />
            <Skeleton className="h-4 w-24" />
            <Skeleton className="h-6 w-20 rounded-full" />
            <Skeleton className="h-8 w-16 rounded-lg ml-auto" />
          </div>
        ))}
      </div>
    </div>
  );
}

export function DetailPageSkeleton() {
  return (
    <div className="space-y-5 zg-fade-in" role="status" aria-label="Loading details">
      <div className="space-y-2">
        <Skeleton className="h-3.5 w-36" />
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="space-y-2">
            <Skeleton className="h-7 w-52" />
            <Skeleton className="h-4 w-64" />
          </div>
          <div className="flex gap-2.5">
            <Skeleton className="h-11 w-32 rounded-xl" />
            <Skeleton className="h-11 w-28 rounded-xl" />
          </div>
        </div>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <div className="lg:col-span-7 space-y-5">
          <div className="zg-card p-5 space-y-4">
            <Skeleton className="h-4 w-44" />
            {[0, 1, 2, 3, 4].map((i) => (
              <div key={i} className="flex items-center gap-3.5">
                <Skeleton className="w-7 h-7 rounded-full shrink-0" />
                <div className="space-y-1.5 flex-1">
                  <Skeleton className="h-3.5 w-40" />
                  <Skeleton className="h-3 w-56" />
                </div>
              </div>
            ))}
          </div>
          <div className="zg-card p-5 space-y-3">
            <Skeleton className="h-4 w-32" />
            <Skeleton className="h-4 w-full" />
            <Skeleton className="h-4 w-3/4" />
          </div>
        </div>
        <div className="lg:col-span-5 space-y-4">
          {[0, 1, 2].map((c) => (
            <div key={c} className="zg-card p-5 space-y-3">
              <Skeleton className="h-4 w-28" />
              <Skeleton className="h-4 w-full" />
              <Skeleton className="h-4 w-2/3" />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

export function SplitPaneSkeleton() {
  return (
    <div className="space-y-5 zg-fade-in" role="status" aria-label="Loading workspace">
      <div className="space-y-2">
        <Skeleton className="h-7 w-40" />
        <Skeleton className="h-4 w-64" />
      </div>
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <div className="lg:col-span-4 space-y-2.5">
          {[0, 1, 2, 3].map((i) => (
            <div key={i} className="zg-card p-4 space-y-2">
              <div className="flex justify-between">
                <Skeleton className="h-3.5 w-16" />
                <Skeleton className="h-5 w-20 rounded-full" />
              </div>
              <Skeleton className="h-4 w-44" />
              <Skeleton className="h-3 w-36" />
            </div>
          ))}
        </div>
        <div className="lg:col-span-8 zg-card p-5 space-y-4 min-h-[420px]">
          <div className="flex justify-between pb-4 border-b" style={{ borderColor: 'var(--zg-line)' }}>
            <Skeleton className="h-5 w-64" />
            <div className="flex gap-2">
              <Skeleton className="h-8 w-24 rounded-lg" />
              <Skeleton className="h-8 w-20 rounded-lg" />
            </div>
          </div>
          <div className="space-y-3 py-4">
            <Skeleton className="h-14 w-72 rounded-2xl" />
            <Skeleton className="h-14 w-64 rounded-2xl ml-auto" />
          </div>
        </div>
      </div>
    </div>
  );
}
