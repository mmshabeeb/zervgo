export function StageBar({ stage, cancelled }: { stage: number; cancelled?: boolean }) {
  return (
    <div className="flex items-center gap-1" aria-label={`Stage ${stage} of 6`}>
      {[1, 2, 3, 4, 5, 6].map((idx) => {
        const active = idx <= stage;
        return (
          <span
            key={idx}
            className="h-1.5 w-3.5 rounded-full transition-colors"
            style={{
              backgroundColor: active
                ? cancelled
                  ? 'var(--zg-danger)'
                  : 'var(--zg-info)'
                : 'var(--zg-line)',
            }}
          />
        );
      })}
    </div>
  );
}
