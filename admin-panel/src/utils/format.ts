/**
 * Formats integer paise to whole rupees rounded half-up (BR-PRICE-03),
 * using Indian number grouping (e.g., 98420000 -> "₹9,84,200").
 */
export function formatInr(paise: number): string {
  const negative = paise < 0;
  const absPaise = Math.abs(paise);
  const wholeRupees = Math.floor((absPaise + 50) / 100);
  const formatted = wholeRupees.toLocaleString('en-IN');
  return `${negative ? '−' : ''}₹${formatted}`;
}

export function getInitials(name: string): string {
  const parts = name.trim().split(/\s+/);
  if (parts.length === 0) return 'ZG';
  if (parts.length === 1) return parts[0].slice(0, 2).toUpperCase();
  return `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
}

export function exportRowsToCsv(filename: string, headers: string[], rows: (string | number | boolean)[][]): void {
  const escape = (val: string | number | boolean) => {
    const str = String(val ?? '');
    if (str.includes(',') || str.includes('"') || str.includes('\n')) {
      return `"${str.replace(/"/g, '""')}"`;
    }
    return str;
  };
  const csv = [headers.map(escape).join(','), ...rows.map((r) => r.map(escape).join(','))].join('\n');
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}
