import { Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { Pool } from 'pg';
import Redis from 'ioredis';
import {
  BookingDraftEntity,
  CategoryEntity,
  OrderEntity,
  PartnerEntity,
  PromoEntity,
  PayoutEntity,
  ReviewEntity,
  UserEntity,
  AuditLogEntity,
} from './types';

export interface OtpRecord {
  hash: string;
  plainDev: string;
  expiresAt: number;
  attempts: number;
  lockedUntil?: number;
}

export interface RefreshRecord {
  familyId: string;
  userId: string;
  app: 'customer' | 'partner' | 'admin';
  role: string;
  deviceId: string;
  used: boolean;
  revoked: boolean;
}

export interface CityEntity {
  id: string;
  name: string;
  state: string;
  is_live: boolean;
  areas: string[];
}

export interface AddressEntity {
  id: string;
  customer_id: string;
  label: string;
  flat: string;
  street: string;
  area: string;
  pincode: string;
  city: string;
  lat: number;
  lng: number;
  is_default: boolean;
}

export interface TicketEntity {
  id: string;
  requester_id: string;
  requester_type: 'customer' | 'partner';
  order_id?: string;
  subject: string;
  priority: 'High' | 'Medium' | 'Low';
  status: 'Open' | 'In progress' | 'Resolved';
  messages: { id: string; sender: string; body: string; at: string }[];
}

export interface AdminUserEntity {
  id: string;
  name: string;
  email: string;
  phone: string;
  role: 'owner' | 'admin' | 'support' | 'finance';
  two_factor_enabled: boolean;
  status: 'Active' | 'Invited' | 'Disabled';
}

@Injectable()
export class StoreService implements OnModuleInit, OnModuleDestroy {
  private pgPool?: Pool;
  private redis?: Redis;

  users = new Map<string, UserEntity>();
  partners = new Map<string, PartnerEntity>();
  categories = new Map<string, CategoryEntity>();
  cities = new Map<string, CityEntity>();
  addresses = new Map<string, AddressEntity>();
  drafts = new Map<string, BookingDraftEntity>();
  orders = new Map<string, OrderEntity>();
  promos = new Map<string, PromoEntity>();
  reviews = new Map<string, ReviewEntity>();
  payouts = new Map<string, PayoutEntity>();
  favorites = new Set<string>(); // `${customerId}:${partnerId}`
  conversations = new Map<string, { id: string; order_id: string; participants: string[]; read_only: boolean; messages: { id: string; sender_id: string; body: string; at: string }[] }>();
  tickets = new Map<string, TicketEntity>();
  adminUsers = new Map<string, AdminUserEntity>();
  auditLogs: AuditLogEntity[] = [];

  otpStore = new Map<string, OtpRecord>();
  otpSendCounts = new Map<string, { count: number; windowStart: number }>();
  refreshTokens = new Map<string, RefreshRecord>();
  idempotencyKeys = new Map<string, OrderEntity>();
  processedWebhooks = new Set<string>();

  serviceRules = { max_travel_radius_km: 25, auto_assign_nearest: false };

  constructor() {
    this.seed();
  }

  async onModuleInit() {
    if (process.env.DATABASE_URL) {
      this.pgPool = new Pool({ connectionString: process.env.DATABASE_URL });
    }
    if (process.env.REDIS_URL) {
      this.redis = new Redis(process.env.REDIS_URL, { lazyConnect: true });
    }
  }

  async onModuleDestroy() {
    await this.pgPool?.end();
    await this.redis?.quit();
  }

  get mode(): 'postgres' | 'memory' {
    return this.pgPool ? 'postgres' : 'memory';
  }

  reset() {
    this.users.clear();
    this.partners.clear();
    this.categories.clear();
    this.cities.clear();
    this.addresses.clear();
    this.drafts.clear();
    this.orders.clear();
    this.promos.clear();
    this.reviews.clear();
    this.payouts.clear();
    this.favorites.clear();
    this.conversations.clear();
    this.tickets.clear();
    this.adminUsers.clear();
    this.auditLogs = [];
    this.otpStore.clear();
    this.otpSendCounts.clear();
    this.refreshTokens.clear();
    this.idempotencyKeys.clear();
    this.processedWebhooks.clear();
    this.seed();
  }

  computePartnerCompleteness(p: PartnerEntity) {
    const steps = [
      { key: 'categories', weight: 15, done: p.category_ids.length >= 1 && p.category_ids.length <= 5 },
      {
        key: 'profile',
        weight: 20,
        done:
          p.display_name.trim().length >= 2 &&
          p.about.trim().length >= 30 &&
          p.languages.length >= 1 &&
          p.work_photos.length >= 3,
      },
      { key: 'service_area', weight: 15, done: Boolean(p.service_area && p.service_area.radius_km >= 1 && p.service_area.radius_km <= 25) },
      {
        key: 'pricing',
        weight: 15,
        done: p.category_ids.length > 0 && p.category_ids.every((cid) => Boolean(p.pricing[cid]?.hourly > 0 && p.pricing[cid]?.contractTypes.length > 0)),
      },
      { key: 'preferences', weight: 5, done: p.preferences.workModes.length >= 1 },
      { key: 'availability', weight: 10, done: p.working_days.length >= 1 },
      {
        key: 'kyc',
        weight: 20,
        done: Boolean(p.kyc && p.kyc.front_key && p.kyc.back_key && p.kyc.number_last4 && p.kyc.consent),
      },
    ];
    const percent = steps.reduce((acc, s) => acc + (s.done ? s.weight : 0), 0);
    p.completeness = percent;
    return {
      percent,
      steps,
      can_go_online: percent === 100 && p.verification_status === 'approved',
      verification_status: p.verification_status,
    };
  }

  recordAudit(actor: string, actorRole: string, action: string, entity: string, before: Record<string, unknown>, after: Record<string, unknown>) {
    this.auditLogs.unshift({
      id: `aud_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
      actor,
      actor_role: actorRole,
      action,
      entity,
      before,
      after,
      at: new Date().toISOString(),
    });
  }

  private seed() {
    const cats: [string, string, string, number, number, boolean][] = [
      ['c_electrician', 'Electrician', 'zap', 29900, 44900, true],
      ['c_plumber', 'Plumber', 'wrench', 24900, 39900, true],
      ['c_ac', 'AC repair', 'snowflake', 34900, 49900, true],
      ['c_carpenter', 'Carpenter', 'hammer', 29900, 44900, true],
      ['c_driver', 'Driver', 'car', 19900, 29900, true],
      ['c_cook', 'Cook', 'utensils', 24900, 34900, true],
      ['c_cleaner', 'House cleaner', 'sparkles', 14900, 24900, true],
      ['c_painter', 'Painter', 'paintbrush', 29900, 44900, false],
      ['c_mechanic', 'Mechanic', 'cog', 29900, 49900, true],
      ['c_gardener', 'Gardener', 'sprout', 19900, 34900, true],
      ['c_security', 'Security', 'shield', 19900, 34900, true],
      ['c_babysitter', 'Babysitter', 'baby', 24900, 39900, true],
      ['c_elder_care', 'Elder care', 'heart', 24900, 44900, true],
      ['c_laundry', 'Laundry', 'shirt', 14900, 24900, true],
      ['c_pest_control', 'Pest control', 'bug', 29900, 59900, true],
      ['c_mason', 'Mason', 'brick-wall', 29900, 49900, true],
      ['c_welder', 'Welder', 'flame', 29900, 49900, true],
      ['c_tailor', 'Tailor', 'scissors', 19900, 34900, true],
      ['c_barber', 'Barber', 'scissors', 19900, 34900, true],
      ['c_beautician', 'Beautician', 'sparkles', 29900, 59900, true],
      ['c_massage', 'Massage', 'waves', 34900, 69900, true],
      ['c_movers', 'Movers', 'package', 29900, 59900, true],
      ['c_appliances', 'Appliances', 'refrigerator', 29900, 49900, true],
      ['c_cctv', 'CCTV', 'cctv', 34900, 59900, true],
      ['c_water_purifier', 'Water purifier', 'droplet', 24900, 44900, true],
      ['c_tutor', 'Tutor', 'book-open', 29900, 69900, true],
      ['c_photographer', 'Photographer', 'camera', 49900, 149900, true],
      ['c_event_helper', 'Event helper', 'flag', 19900, 34900, true],
      ['c_car_wash', 'Car wash', 'car', 19900, 39900, true],
      ['c_delivery', 'Delivery', 'truck', 14900, 29900, true],
    ];
    cats.forEach(([id, name, icon, minH, maxH, isActive], i) => {
      this.categories.set(id, {
        id,
        name,
        icon,
        description: `${name} doorstep services.`,
        min_hourly: minH,
        max_hourly: maxH,
        contract_types_allowed: ['fixed', 'per_hour', 'per_sqft', 'per_work'],
        required_documents: ['aadhaar'],
        is_active: isActive,
        sort_order: i + 1,
      });
    });

    this.cities.set('city_blr', {
      id: 'city_blr',
      name: 'Bengaluru',
      state: 'Karnataka',
      is_live: true,
      areas: ['Indiranagar', 'Koramangala', 'HSR Layout', 'Whitefield'],
    });
    this.cities.set('city_hyd', {
      id: 'city_hyd',
      name: 'Hyderabad',
      state: 'Telangana',
      is_live: true,
      areas: ['Jubilee Hills', 'Banjara Hills'],
    });
    this.cities.set('city_del', {
      id: 'city_del',
      name: 'Delhi NCR',
      state: 'Delhi',
      is_live: false,
      areas: [],
    });

    this.users.set('u_c1', {
      id: 'u_c1',
      role: 'customer',
      phone: '+919876543210',
      email: 'aarav@example.com',
      name: 'Aarav Mehta',
      status: 'active',
      theme_pref: 'light',
      created_at: '2026-10-01T10:00:00Z',
    });

    this.addresses.set('a_17', {
      id: 'a_17',
      customer_id: 'u_c1',
      label: 'Home',
      flat: 'Flat 402, Sunrise Apartments',
      street: '12th Main Road',
      area: 'Indiranagar',
      pincode: '560038',
      city: 'Bengaluru',
      lat: 12.9784,
      lng: 77.6408,
      is_default: true,
    });

    // Seed verified partner p_81 (Suresh Kumar) & p_82 (Ravi Kumar) in Bengaluru
    this.users.set('p_81', {
      id: 'p_81',
      role: 'partner',
      phone: '+919876543210',
      name: 'Suresh Kumar',
      status: 'active',
      theme_pref: 'light',
      created_at: '2026-10-05T10:00:00Z',
    });
    this.partners.set('p_81', {
      user_id: 'p_81',
      display_name: 'Suresh Kumar',
      about: 'Specialist in split and window AC installation, gas refill and servicing. Punctual and tidy.',
      years_exp: 8,
      languages: ['Hindi', 'English', 'Kannada'],
      work_photos: ['p1.jpg', 'p2.jpg', 'p3.jpg'],
      category_ids: ['c_ac', 'c_electrician'],
      pricing: {
        c_ac: { hourly: 34900, halfDay: 120000, daily: 220000, weekly: 1250000, contractTypes: ['fixed', 'per_hour', 'per_sqft'], perSqftRate: 2500 },
        c_electrician: { hourly: 34900, halfDay: 120000, daily: 220000, weekly: 1250000, contractTypes: ['fixed', 'per_hour'], perSqftRate: 0 },
      },
      preferences: { flags: { overtime: true, owns_tools: true }, workModes: ['hourly', 'single_day', 'multi_day', 'weekly', 'contract'] },
      working_days: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
      service_area: { lat: 12.9784, lng: 77.6408, address: 'Indiranagar, Bengaluru', city: 'Bengaluru', radius_km: 10 },
      kyc: { front_key: 'kyc/p81_f.jpg', back_key: 'kyc/p81_b.jpg', number_last4: '1234', consent: true, background_check: 'clear' },
      verification_status: 'approved',
      completeness: 100,
      is_available: true,
      is_featured: true,
      strikes_count: 0,
      rating_avg: 4.88,
      rating_count: 312,
      sum_of_ratings: 1525,
      jobs_completed: 312,
      median_response_seconds: 60,
      bank_account: 'HDFC Bank ••1234',
    });

    this.users.set('p_82', {
      id: 'p_82',
      role: 'partner',
      phone: '+919550044556',
      name: 'Ravi Kumar',
      status: 'active',
      theme_pref: 'light',
      created_at: '2026-10-10T10:00:00Z',
    });
    this.partners.set('p_82', {
      user_id: 'p_82',
      display_name: 'Ravi Kumar',
      about: 'Experienced AC technician and appliance service professional across Bengaluru.',
      years_exp: 6,
      languages: ['English', 'Kannada'],
      work_photos: ['r1.jpg', 'r2.jpg', 'r3.jpg'],
      category_ids: ['c_ac'],
      pricing: {
        c_ac: { hourly: 39900, halfDay: 135000, daily: 240000, weekly: 1350000, contractTypes: ['fixed', 'per_hour'], perSqftRate: 0 },
      },
      preferences: { flags: { owns_tools: true }, workModes: ['hourly', 'single_day'] },
      working_days: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
      service_area: { lat: 12.9716, lng: 77.5946, address: 'MG Road, Bengaluru', city: 'Bengaluru', radius_km: 12 },
      kyc: { front_key: 'kyc/p82_f.jpg', back_key: 'kyc/p82_b.jpg', number_last4: '4455', consent: true, background_check: 'clear' },
      verification_status: 'approved',
      completeness: 100,
      is_available: true,
      is_featured: true,
      strikes_count: 0,
      rating_avg: 4.78,
      rating_count: 205,
      sum_of_ratings: 980,
      jobs_completed: 205,
      median_response_seconds: 75,
      bank_account: 'ICICI Bank ••4455',
    });

    // Pending partner p_83 (Priya Rao) for KYC review testing
    this.users.set('p_83', {
      id: 'p_83',
      role: 'partner',
      phone: '+919812345670',
      name: 'Priya Rao',
      status: 'active',
      theme_pref: 'light',
      created_at: '2026-12-13T10:00:00Z',
    });
    this.partners.set('p_83', {
      user_id: 'p_83',
      display_name: 'Priya Rao',
      about: 'Home-style North and South Indian cook with 5 years family cooking experience.',
      years_exp: 5,
      languages: ['Hindi', 'English'],
      work_photos: ['c1.jpg', 'c2.jpg', 'c3.jpg'],
      category_ids: ['c_cook'],
      pricing: {
        c_cook: { hourly: 29900, halfDay: 110000, daily: 220000, weekly: 1180000, contractTypes: ['per_hour', 'fixed'], perSqftRate: 0 },
      },
      preferences: { flags: { owns_tools: true }, workModes: ['hourly', 'single_day'] },
      working_days: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
      service_area: { lat: 12.9352, lng: 77.6245, address: 'Koramangala, Bengaluru', city: 'Bengaluru', radius_km: 8 },
      kyc: { front_key: 'kyc/p83_f.jpg', back_key: 'kyc/p83_b.jpg', number_last4: '5678', consent: true, background_check: 'clear' },
      verification_status: 'in_review',
      completeness: 100,
      is_available: false,
      is_featured: false,
      strikes_count: 0,
      rating_avg: 4.0,
      rating_count: 0,
      sum_of_ratings: 0,
      jobs_completed: 0,
      median_response_seconds: 90,
    });

    this.promos.set('ZERV100', {
      code: 'ZERV100',
      type: 'flat',
      value: 10000, // paise
      min_order: 50000,
      valid_until: '2026-12-31T23:59:59Z',
      usage_limit: 1000,
      used_count: 412,
      applies_to: 'all',
      is_active: true,
    });
    this.promos.set('EXPIRED10', {
      code: 'EXPIRED10',
      type: 'flat',
      value: 10000,
      min_order: 10000,
      valid_until: '2025-01-01T00:00:00Z',
      usage_limit: 100,
      used_count: 10,
      applies_to: 'all',
      is_active: true,
    });

    this.adminUsers.set('adm_owner', {
      id: 'adm_owner',
      name: 'Owner',
      email: 'owner@zervgo.example',
      phone: '+919876543210',
      role: 'owner',
      two_factor_enabled: true,
      status: 'Active',
    });
    this.adminUsers.set('adm_admin', {
      id: 'adm_admin',
      name: 'Asha Nair',
      email: 'asha@zervgo.example',
      phone: '+919820011223',
      role: 'admin',
      two_factor_enabled: true,
      status: 'Active',
    });
    this.adminUsers.set('adm_support', {
      id: 'adm_support',
      name: 'Dev Menon',
      email: 'dev@zervgo.example',
      phone: '+919830044556',
      role: 'support',
      two_factor_enabled: false,
      status: 'Active',
    });
    this.adminUsers.set('adm_finance', {
      id: 'adm_finance',
      name: 'Kiran Rao',
      email: 'kiran@zervgo.example',
      phone: '+919840077889',
      role: 'finance',
      two_factor_enabled: true,
      status: 'Active',
    });
  }
}
