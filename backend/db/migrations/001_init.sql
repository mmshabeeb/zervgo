-- ZervGo PostgreSQL + PostGIS Schema (Platform Workflows & Logic Section 19)
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS citext;

CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  role TEXT NOT NULL CHECK (role IN ('customer', 'partner', 'admin')),
  phone TEXT NOT NULL,
  email TEXT,
  name TEXT NOT NULL,
  photo_url TEXT,
  auth_providers TEXT[] NOT NULL DEFAULT ARRAY['phone'],
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'blocked')),
  theme_pref TEXT NOT NULL DEFAULT 'system' CHECK (theme_pref IN ('light', 'dark', 'system')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (phone, role)
);

CREATE TABLE IF NOT EXISTS categories (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  icon TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  min_hourly INTEGER NOT NULL,
  max_hourly INTEGER NOT NULL,
  contract_types_allowed TEXT[] NOT NULL,
  required_documents TEXT[] NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  sort_order INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS cities (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  state TEXT NOT NULL,
  is_live BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS areas (
  id TEXT PRIMARY KEY,
  city_id TEXT NOT NULL REFERENCES cities(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  pincode TEXT,
  boundary GEOGRAPHY(Polygon, 4326)
);

CREATE TABLE IF NOT EXISTS partner_profiles (
  user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  display_name TEXT NOT NULL,
  photo_url TEXT,
  cover_url TEXT,
  about TEXT NOT NULL DEFAULT '',
  years_exp INTEGER NOT NULL DEFAULT 0,
  languages TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  verification_status TEXT NOT NULL DEFAULT 'draft'
    CHECK (verification_status IN ('draft', 'submitted', 'in_review', 'approved', 'rejected', 'suspended')),
  completeness INTEGER NOT NULL DEFAULT 0,
  is_available BOOLEAN NOT NULL DEFAULT FALSE,
  is_featured BOOLEAN NOT NULL DEFAULT FALSE,
  strikes_count INTEGER NOT NULL DEFAULT 0,
  suspended_until TIMESTAMPTZ,
  rating_avg NUMERIC(3,2) NOT NULL DEFAULT 4.00,
  rating_count INTEGER NOT NULL DEFAULT 0,
  jobs_completed INTEGER NOT NULL DEFAULT 0,
  median_response_seconds INTEGER NOT NULL DEFAULT 90,
  bank_account_masked TEXT
);

CREATE TABLE IF NOT EXISTS partner_categories (
  partner_id TEXT NOT NULL REFERENCES partner_profiles(user_id) ON DELETE CASCADE,
  category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
  hourly INTEGER NOT NULL,
  half_day INTEGER NOT NULL,
  daily INTEGER NOT NULL,
  weekly INTEGER NOT NULL,
  contract_types TEXT[] NOT NULL DEFAULT ARRAY['per_hour'],
  per_sqft_rate INTEGER NOT NULL DEFAULT 0,
  per_work_rate INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (partner_id, category_id)
);

CREATE TABLE IF NOT EXISTS partner_prefs_availability (
  partner_id TEXT PRIMARY KEY REFERENCES partner_profiles(user_id) ON DELETE CASCADE,
  flags JSONB NOT NULL DEFAULT '{}'::jsonb,
  work_modes TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  working_days TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[]
);

CREATE TABLE IF NOT EXISTS service_areas (
  partner_id TEXT PRIMARY KEY REFERENCES partner_profiles(user_id) ON DELETE CASCADE,
  base_location GEOGRAPHY(Point, 4326) NOT NULL,
  address TEXT NOT NULL,
  city TEXT NOT NULL,
  radius_km INTEGER NOT NULL CHECK (radius_km BETWEEN 1 AND 25)
);
CREATE INDEX IF NOT EXISTS idx_service_areas_gist ON service_areas USING GIST (base_location);

CREATE TABLE IF NOT EXISTS kyc_documents (
  id TEXT PRIMARY KEY,
  partner_id TEXT NOT NULL REFERENCES partner_profiles(user_id) ON DELETE CASCADE,
  type TEXT NOT NULL DEFAULT 'aadhaar',
  front_key TEXT NOT NULL,
  back_key TEXT NOT NULL,
  number_last4 TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  background_check_result TEXT NOT NULL DEFAULT 'clear',
  reviewed_by TEXT,
  reviewed_at TIMESTAMPTZ,
  reason TEXT
);

CREATE TABLE IF NOT EXISTS addresses (
  id TEXT PRIMARY KEY,
  customer_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  label TEXT NOT NULL,
  fields JSONB NOT NULL,
  location GEOGRAPHY(Point, 4326) NOT NULL,
  is_default BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS promo_codes (
  code CITEXT PRIMARY KEY,
  type TEXT NOT NULL CHECK (type IN ('flat', 'percent')),
  value INTEGER NOT NULL,
  max_cap INTEGER,
  min_order INTEGER NOT NULL DEFAULT 0,
  valid_until TIMESTAMPTZ NOT NULL,
  usage_limit INTEGER NOT NULL DEFAULT 1000,
  per_user_limit INTEGER NOT NULL DEFAULT 1,
  applies_to TEXT NOT NULL DEFAULT 'all',
  used_count INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS orders (
  id TEXT PRIMARY KEY,
  customer_id TEXT NOT NULL REFERENCES users(id),
  partner_id TEXT REFERENCES partner_profiles(user_id),
  category_id TEXT NOT NULL REFERENCES categories(id),
  mode TEXT NOT NULL CHECK (mode IN ('hourly', 'single_day', 'multi_day', 'weekly', 'fixed', 'per_sqft', 'per_work')),
  start_at TIMESTAMPTZ NOT NULL,
  hours INTEGER NOT NULL,
  address_snapshot JSONB NOT NULL,
  price JSONB NOT NULL,
  promo_code TEXT,
  status TEXT NOT NULL,
  stage INTEGER NOT NULL DEFAULT 0,
  otp_hash TEXT,
  otp_attempts INTEGER NOT NULL DEFAULT 0,
  otp_locked_until TIMESTAMPTZ,
  parent_order_id TEXT REFERENCES orders(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_orders_customer_status ON orders (customer_id, status);
CREATE INDEX IF NOT EXISTS idx_orders_partner_status ON orders (partner_id, status);
CREATE INDEX IF NOT EXISTS idx_orders_start_at ON orders (start_at);

CREATE TABLE IF NOT EXISTS order_events (
  id BIGSERIAL PRIMARY KEY,
  order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
  stage INTEGER NOT NULL,
  status TEXT NOT NULL,
  at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  actor TEXT NOT NULL,
  meta JSONB NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE IF NOT EXISTS payments (
  id TEXT PRIMARY KEY,
  order_id TEXT NOT NULL REFERENCES orders(id),
  method TEXT NOT NULL,
  gateway_ref TEXT UNIQUE,
  idempotency_key TEXT UNIQUE,
  amount INTEGER NOT NULL,
  status TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS refunds (
  id TEXT PRIMARY KEY,
  order_id TEXT NOT NULL REFERENCES orders(id),
  amount INTEGER NOT NULL,
  reason TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'processed',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS payouts (
  id TEXT PRIMARY KEY,
  partner_id TEXT NOT NULL REFERENCES partner_profiles(user_id),
  week_label TEXT NOT NULL,
  amount INTEGER NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('scheduled', 'processing', 'paid', 'failed')),
  retry_count INTEGER NOT NULL DEFAULT 0,
  bank_ref TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS reviews (
  id TEXT PRIMARY KEY,
  order_id TEXT UNIQUE NOT NULL REFERENCES orders(id),
  customer_id TEXT NOT NULL REFERENCES users(id),
  partner_id TEXT NOT NULL REFERENCES partner_profiles(user_id),
  rating INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),
  text TEXT NOT NULL DEFAULT '',
  photos TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  status TEXT NOT NULL DEFAULT 'published' CHECK (status IN ('published', 'flagged', 'hidden')),
  partner_reply TEXT,
  reported_by_partner BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_reviews_partner_status ON reviews (partner_id, status);

CREATE TABLE IF NOT EXISTS favorites (
  customer_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  partner_id TEXT NOT NULL REFERENCES partner_profiles(user_id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (customer_id, partner_id)
);

CREATE TABLE IF NOT EXISTS conversations (
  id TEXT PRIMARY KEY,
  order_id TEXT REFERENCES orders(id),
  participants TEXT[] NOT NULL,
  is_read_only BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS messages (
  id TEXT PRIMARY KEY,
  conversation_id TEXT NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id TEXT NOT NULL,
  body TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'text',
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tickets (
  id TEXT PRIMARY KEY,
  requester_id TEXT NOT NULL,
  requester_type TEXT NOT NULL,
  order_id TEXT REFERENCES orders(id),
  subject TEXT NOT NULL,
  priority TEXT NOT NULL CHECK (priority IN ('High', 'Medium', 'Low')),
  status TEXT NOT NULL CHECK (status IN ('Open', 'In progress', 'Resolved')),
  assignee TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ticket_messages (
  id TEXT PRIMARY KEY,
  ticket_id TEXT NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
  sender TEXT NOT NULL,
  body TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS admin_users (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  phone TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('owner', 'admin', 'support', 'finance')),
  permissions JSONB NOT NULL DEFAULT '{}'::jsonb,
  two_factor_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  status TEXT NOT NULL DEFAULT 'Active',
  last_active TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id BIGSERIAL PRIMARY KEY,
  actor TEXT NOT NULL,
  actor_role TEXT NOT NULL,
  action TEXT NOT NULL,
  entity TEXT NOT NULL,
  before_val JSONB NOT NULL DEFAULT '{}'::jsonb,
  after_val JSONB NOT NULL DEFAULT '{}'::jsonb,
  ip TEXT,
  at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
