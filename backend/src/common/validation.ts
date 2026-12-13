import crypto from 'crypto';

const INDIAN_MOBILE_RE = /^\+91[6-9]\d{9}$/;
const NAME_RE = /^[A-Za-z .\-]{2,60}$/;
const PROMO_RE = /^[A-Z0-9]{4,16}$/;

const VERHOEFF_D = [
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  [1, 2, 3, 4, 0, 6, 7, 8, 9, 5],
  [2, 3, 4, 0, 1, 7, 8, 9, 5, 6],
  [3, 4, 0, 1, 2, 8, 9, 5, 6, 7],
  [4, 0, 1, 2, 3, 9, 5, 6, 7, 8],
  [5, 9, 8, 7, 6, 0, 4, 3, 2, 1],
  [6, 5, 9, 8, 7, 1, 0, 4, 3, 2],
  [7, 6, 5, 9, 8, 2, 1, 0, 4, 3],
  [8, 7, 6, 5, 9, 3, 2, 1, 0, 4],
  [9, 8, 7, 6, 5, 4, 3, 2, 1, 0],
];

const VERHOEFF_P = [
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  [1, 5, 7, 6, 2, 8, 3, 0, 9, 4],
  [5, 8, 0, 3, 7, 9, 6, 1, 4, 2],
  [8, 9, 1, 6, 0, 4, 3, 5, 2, 7],
  [9, 4, 5, 3, 1, 2, 6, 8, 7, 0],
  [4, 2, 8, 6, 5, 7, 3, 9, 0, 1],
  [2, 7, 9, 3, 8, 0, 6, 4, 1, 5],
  [7, 0, 4, 6, 9, 1, 3, 2, 5, 8],
];

export function normalizeIndianPhone(raw: string): string {
  const digits = raw.replace(/\s+/g, '');
  if (digits.startsWith('+91')) return digits;
  if (/^[6-9]\d{9}$/.test(digits)) return `+91${digits}`;
  return digits;
}

export function isValidIndianPhone(raw: string): boolean {
  return INDIAN_MOBILE_RE.test(normalizeIndianPhone(raw));
}

export function isValidName(raw: string): boolean {
  return NAME_RE.test(raw.trim());
}

export function isValidPromoCode(raw: string): boolean {
  return PROMO_RE.test(raw.trim().toUpperCase());
}

export function isValidAadhaar(raw: string): boolean {
  const digits = raw.replace(/\s+/g, '');
  if (!/^\d{12}$/.test(digits)) return false;
  let c = 0;
  for (let i = 0; i < digits.length; i++) {
    const num = Number(digits[digits.length - 1 - i]);
    c = VERHOEFF_D[c][VERHOEFF_P[i % 8][num]];
  }
  return c === 0;
}

export function sha256(input: string): string {
  return crypto.createHash('sha256').update(input).digest('hex');
}

/**
 * Haversine distance in km; matches PostGIS geography point-to-point distance
 * and provides fallback ETA at 25 km/h when Google Distance Matrix is unavailable.
 */
export function haversineKm(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const R = 6371;
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
}

export function estimateEtaMinutes(distanceKm: number): number {
  return Math.max(5, Math.round((distanceKm / 25) * 60));
}

/** BR-DISC-04 Bayesian rating formula */
export function computeBayesianRating(sumOfRatings: number, reviewCount: number): number {
  return Number(((10 * 4.0 + sumOfRatings) / (10 + reviewCount)).toFixed(2));
}

/** BR-DISC-03 Recommended score */
export function computeRecommendedScore(params: {
  distanceKm: number;
  radiusKm: number;
  bayesianRating: number;
  completionRate: number;
  medianResponseSeconds: number;
  isFeatured: boolean;
}): number {
  const distanceScore = Math.max(0, 1 - params.distanceKm / Math.max(1, params.radiusKm));
  const ratingScore = params.bayesianRating / 5;
  const responseScore = 1 - Math.min(params.medianResponseSeconds / 150, 1);
  const featuredBoost = params.isFeatured ? 1 : 0;
  return (
    0.35 * distanceScore +
    0.30 * ratingScore +
    0.15 * params.completionRate +
    0.10 * responseScore +
    0.10 * featuredBoost
  );
}

/** BR-PRICE-01..04 server-side draft price computation in integer paise */
export function computeBookingPrice(params: {
  mode: 'hourly' | 'half_day' | 'single_day' | 'multi_day' | 'weekly' | 'fixed' | 'per_sqft' | 'per_work';
  hours?: number;
  daysCount?: number;
  quotedAmountPaise?: number;
  rates: { hourly: number; halfDay: number; daily: number; weekly: number };
  promoDiscountPaise?: number;
}) {
  let unit = params.rates.hourly;
  let units = 1;

  switch (params.mode) {
    case 'hourly':
      units = Math.min(12, Math.max(1, params.hours ?? 1));
      unit = params.rates.hourly;
      break;
    case 'half_day':
      units = 1;
      unit = params.rates.halfDay;
      break;
    case 'single_day':
      units = 1;
      unit = params.rates.daily;
      break;
    case 'multi_day':
      units = Math.min(30, Math.max(1, params.daysCount ?? 1));
      unit = params.rates.daily;
      break;
    case 'weekly':
      units = 1;
      unit = params.rates.weekly;
      break;
    case 'fixed':
    case 'per_sqft':
    case 'per_work':
      units = 1;
      unit = Math.max(0, params.quotedAmountPaise ?? 0);
      break;
  }

  const subtotal = unit * units;
  const promo = Math.max(0, params.promoDiscountPaise ?? 0);
  const total = Math.max(0, subtotal - promo);
  return {
    unit,
    units,
    subtotal,
    promo,
    total,
    currency: 'INR' as const,
    inclusive_of_service_charges: true as const,
  };
}
