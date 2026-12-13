export type VerificationStatus =
  | 'draft'
  | 'submitted'
  | 'in_review'
  | 'approved'
  | 'rejected'
  | 'suspended';

export type OrderStatus =
  | 'payment_pending'
  | 'requested'
  | 'confirmed'
  | 'on_the_way'
  | 'arrived'
  | 'in_progress'
  | 'completed'
  | 'invoiced'
  | 'declined'
  | 'expired'
  | 'cancelled';

export interface UserEntity {
  id: string;
  role: 'customer' | 'partner' | 'admin';
  phone: string;
  email?: string;
  name: string;
  status: 'active' | 'blocked';
  theme_pref: 'light' | 'dark' | 'system';
  created_at: string;
}

export interface CategoryEntity {
  id: string;
  name: string;
  icon: string;
  description: string;
  min_hourly: number;
  max_hourly: number;
  contract_types_allowed: string[];
  required_documents: string[];
  is_active: boolean;
  sort_order: number;
}

export interface PartnerEntity {
  user_id: string;
  display_name: string;
  about: string;
  years_exp: number;
  languages: string[];
  work_photos: string[];
  category_ids: string[];
  pricing: Record<string, { hourly: number; halfDay: number; daily: number; weekly: number; contractTypes: string[]; perSqftRate: number }>;
  preferences: { flags: Record<string, boolean>; workModes: string[] };
  working_days: string[];
  service_area?: { lat: number; lng: number; address: string; city: string; radius_km: number };
  kyc?: { front_key: string; back_key: string; number_last4: string; consent: boolean; background_check: 'clear' | 'consider' | 'pending'; reason?: string };
  verification_status: VerificationStatus;
  completeness: number;
  is_available: boolean;
  is_featured: boolean;
  strikes_count: number;
  rating_avg: number;
  rating_count: number;
  sum_of_ratings: number;
  jobs_completed: number;
  median_response_seconds: number;
  bank_account?: string;
}

export interface BookingDraftEntity {
  id: string;
  customer_id: string;
  partner_id: string;
  category_id: string;
  mode: 'hourly' | 'half_day' | 'single_day' | 'multi_day' | 'weekly' | 'fixed' | 'per_sqft' | 'per_work';
  date: string;
  start_time: string;
  hours: number;
  days_count: number;
  notes: string;
  price: {
    unit: number;
    units: number;
    subtotal: number;
    promo: number;
    total: number;
    currency: 'INR';
    inclusive_of_service_charges: true;
  };
  slot_valid_until: string;
}

export interface OrderEntity {
  id: string;
  customer_id: string;
  partner_id: string | null;
  category_id: string;
  mode: string;
  start_at: string;
  hours: number;
  address_snapshot: { id: string; label: string; address: string; lat: number; lng: number; city: string };
  price: { subtotal: number; promo: number; total: number };
  promo_code?: string;
  payment_method: 'upi' | 'card' | 'pay_after_service';
  payment_status: 'pending' | 'paid' | 'refunded';
  gateway_intent_id?: string;
  status: OrderStatus;
  stage: number;
  otp_hash?: string;
  otp_plain_dev?: string;
  otp_attempts: number;
  otp_locked_until?: number;
  partner_location?: { lat: number; lng: number; eta_min: number };
  events: { stage: number; status: OrderStatus; at: string; actor: string; meta?: Record<string, unknown> }[];
  created_at: string;
}

export interface PromoEntity {
  code: string;
  type: 'flat' | 'percent';
  value: number;
  max_cap?: number;
  min_order: number;
  valid_until: string;
  usage_limit: number;
  used_count: number;
  applies_to: string;
  is_active: boolean;
}

export interface ReviewEntity {
  id: string;
  order_id: string;
  customer_id: string;
  customer_name: string;
  partner_id: string;
  rating: number;
  text: string;
  photos: string[];
  status: 'published' | 'flagged' | 'hidden';
  partner_reply?: string;
  reported_by_partner: boolean;
  created_at: string;
}

export interface PayoutEntity {
  id: string;
  partner_id: string;
  week_label: string;
  amount: number;
  status: 'scheduled' | 'processing' | 'paid' | 'failed';
  retry_count: number;
  created_at: string;
}

export interface AuditLogEntity {
  id: string;
  actor: string;
  actor_role: string;
  action: string;
  entity: string;
  before: Record<string, unknown>;
  after: Record<string, unknown>;
  at: string;
}
