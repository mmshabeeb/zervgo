import React, { useRef } from 'react';

export interface ChipOption {
  key: string;
  label: string;
  count?: number;
}

interface FilterChipsProps {
  options: ChipOption[];
  value: string;
  onChange: (key: string) => void;
  ariaLabel?: string;
}

export function FilterChips({ options, value, onChange, ariaLabel = 'Filter tabs' }: FilterChipsProps) {
  const listRef = useRef<HTMLDivElement>(null);

  const handleKeyDown = (e: React.KeyboardEvent, idx: number) => {
    if (e.key !== 'ArrowRight' && e.key !== 'ArrowLeft') return;
    e.preventDefault();
    const nextIdx = e.key === 'ArrowRight' ? (idx + 1) % options.length : (idx - 1 + options.length) % options.length;
    onChange(options[nextIdx].key);
    const buttons = listRef.current?.querySelectorAll<HTMLButtonElement>('button[role="tab"]');
    buttons?.[nextIdx]?.focus();
  };

  return (
    <div ref={listRef} role="tablist" aria-label={ariaLabel} className="flex flex-wrap items-center gap-2">
      {options.map((opt, idx) => {
        const active = value === opt.key;
        return (
          <button
            key={opt.key}
            type="button"
            role="tab"
            aria-selected={active}
            tabIndex={active ? 0 : -1}
            onClick={() => onChange(opt.key)}
            onKeyDown={(e) => handleKeyDown(e, idx)}
            className="zg-chip px-3.5 py-2 text-[12.5px] font-bold border inline-flex items-center gap-1.5"
            style={{
              backgroundColor: active ? 'var(--zg-red)' : 'var(--zg-surface)',
              borderColor: active ? 'var(--zg-red)' : 'var(--zg-line)',
              color: active ? '#FFFFFF' : 'var(--zg-text-secondary)',
              boxShadow: active ? '0 4px 12px -4px rgba(232, 33, 42, 0.45)' : 'none',
            }}
          >
            <span>{opt.label}</span>
            {typeof opt.count === 'number' && (
              <span
                className="px-1.5 py-0.5 text-[11px] rounded-full font-extrabold"
                style={{
                  backgroundColor: active ? 'rgba(255,255,255,0.22)' : 'var(--zg-surface-muted)',
                  color: active ? '#FFFFFF' : 'var(--zg-text-muted)',
                }}
              >
                {opt.count}
              </span>
            )}
          </button>
        );
      })}
    </div>
  );
}
