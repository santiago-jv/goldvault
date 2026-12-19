-- =============================================================================
-- GoldVault — Relational Database Schema (Supabase / PostgreSQL)
-- Run this script in the SQL Editor of your Supabase project.
-- =============================================================================

-- 1. SPACES (spaces)
CREATE TABLE IF NOT EXISTS public.spaces (
  user_id     uuid        NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  id          text        NOT NULL,
  name        text        NOT NULL,
  emoji       text        NOT NULL DEFAULT '💰',
  categories  jsonb       NOT NULL DEFAULT '[]'::jsonb,
  accounts    jsonb       NOT NULL DEFAULT '[]'::jsonb,
  sources     jsonb       NOT NULL DEFAULT '[]'::jsonb,
  frequents   jsonb       NOT NULL DEFAULT '[]'::jsonb,
  budgets     jsonb       NOT NULL DEFAULT '{}'::jsonb,
  rec_skipped jsonb       NOT NULL DEFAULT '[]'::jsonb,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id)
);

-- 2. SAVINGS GOALS (goals)
CREATE TABLE IF NOT EXISTS public.goals (
  user_id     uuid        NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  id          text        NOT NULL,
  space_id    text        NOT NULL,
  name        text        NOT NULL,
  target      bigint      NOT NULL DEFAULT 0,
  achieved_at timestamptz NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id),
  CONSTRAINT goals_space_fk FOREIGN KEY (user_id, space_id)
    REFERENCES public.spaces(user_id, id) ON DELETE CASCADE
);

-- 3. MOVEMENTS (movements)
CREATE TABLE IF NOT EXISTS public.movements (
  user_id       uuid        NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  id            text        NOT NULL,
  space_id      text        NOT NULL,
  date          text        NOT NULL, -- ISO format YYYY-MM-DD
  type          text        NOT NULL CHECK (type IN ('expense', 'income', 'saving', 'adjustment', 'transfer', 'card_payment', 'loan_payment')),
  desc_txt      text        NULL,     -- Legacy fallback column; primary column is "desc"
  "desc"        text        NULL,
  amount        bigint      NOT NULL DEFAULT 0,
  category      text        NULL,
  account       text        NULL,
  status        text        NOT NULL DEFAULT 'paid' CHECK (status IN ('paid', 'pending', 'planned', 'cancelled')),
  goal_id       text        NULL,
  source        text        NULL,
  orig_currency text        NULL,
  orig_amount   numeric     NULL,
  fx_rate       numeric     NULL,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id),
  CONSTRAINT movements_space_fk FOREIGN KEY (user_id, space_id)
    REFERENCES public.spaces(user_id, id) ON DELETE CASCADE
);

-- Ensure the quoted "desc" column exists on existing deployments
ALTER TABLE public.movements ADD COLUMN IF NOT EXISTS "desc" text NULL;

-- 4. USER PROFILES (profiles)
CREATE TABLE IF NOT EXISTS public.profiles (
  user_id      uuid        PRIMARY KEY DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text        NULL,
  avatar       text        NULL,
  updated_at   timestamptz NOT NULL DEFAULT now()
);

-- 5. REPORTS AND FEEDBACK (reports)
CREATE TABLE IF NOT EXISTS public.reports (
  id          bigserial   PRIMARY KEY,
  user_id     uuid        NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  email       text        NULL,
  kind        text        NOT NULL DEFAULT 'bug' CHECK (kind IN ('bug', 'idea')),
  message     text        NOT NULL,
  app_version text        NULL,
  user_agent  text        NULL,
  context     jsonb       NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- =============================================================================
-- INDEXES FOR SCALABILITY AND FAST QUERIES
-- =============================================================================
CREATE INDEX IF NOT EXISTS idx_movements_user_space_date ON public.movements (user_id, space_id, date DESC);
CREATE INDEX IF NOT EXISTS idx_movements_user_goal       ON public.movements (user_id, goal_id) WHERE goal_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_goals_user_space          ON public.goals     (user_id, space_id);

-- =============================================================================
-- ROW LEVEL SECURITY (RLS) — Users can only read and mutate their own records
-- =============================================================================
ALTER TABLE public.spaces    ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.goals     ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles  ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports   ENABLE ROW LEVEL SECURITY;

-- Policies for spaces
DROP POLICY IF EXISTS "spaces_owner_all" ON public.spaces;
CREATE POLICY "spaces_owner_all" ON public.spaces
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Policies for goals
DROP POLICY IF EXISTS "goals_owner_all" ON public.goals;
CREATE POLICY "goals_owner_all" ON public.goals
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Policies for movements
DROP POLICY IF EXISTS "movements_owner_all" ON public.movements;
CREATE POLICY "movements_owner_all" ON public.movements
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Policies for profiles
DROP POLICY IF EXISTS "profiles_owner_all" ON public.profiles;
CREATE POLICY "profiles_owner_all" ON public.profiles
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Policies for reports (any anonymous or authenticated user may submit a report)
DROP POLICY IF EXISTS "reports_insert_any" ON public.reports;
CREATE POLICY "reports_insert_any" ON public.reports
  FOR INSERT TO anon, authenticated
  WITH CHECK (true);

DROP POLICY IF EXISTS "reports_select_own" ON public.reports;
CREATE POLICY "reports_select_own" ON public.reports
  FOR SELECT TO authenticated
  USING (auth.uid() = user_id);

-- 6. PER-USER API KEYS FOR REST API & MCP AGENTS (api_keys)
-- Only the SHA-256 hex digest (key_hash) and non-secret prefix (key_prefix) are stored.
CREATE TABLE IF NOT EXISTS public.api_keys (
  id           uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid        NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name         text        NOT NULL,
  key_prefix   text        NOT NULL,
  key_hash     text        NOT NULL UNIQUE,
  scopes       text[]      NOT NULL DEFAULT ARRAY['read', 'write']::text[],
  expires_at   timestamptz NULL,
  revoked_at   timestamptz NULL,
  last_used_at timestamptz NULL,
  created_at   timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_api_keys_user_id  ON public.api_keys (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_api_keys_key_hash ON public.api_keys (key_hash);

ALTER TABLE public.api_keys ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "api_keys_owner_all" ON public.api_keys;
CREATE POLICY "api_keys_owner_all" ON public.api_keys
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- =============================================================================
-- 7. CREDIT CARDS & PAYMENT METHOD + DOLARAPP -> MORSE / ARQ MIGRATION
-- =============================================================================
ALTER TABLE public.spaces
  ADD COLUMN IF NOT EXISTS credit_cards jsonb NOT NULL DEFAULT '[]'::jsonb;

ALTER TABLE public.movements
  ADD COLUMN IF NOT EXISTS payment_method text NOT NULL DEFAULT 'account';

-- Idempotent migration: normalize Dollar App / DolarApp / MORSE / Morse Mamá -> Morse and ensure ARQ exists
UPDATE public.movements
SET account = 'Morse'
WHERE account ~* '(dolar\s*app|dollar\s*app|morse)';

UPDATE public.movements
SET auto_bank = 'Morse'
WHERE auto_bank ~* '(dolar\s*app|dollar\s*app|morse)';

UPDATE public.spaces s
SET accounts = (
  SELECT jsonb_agg(DISTINCT elem)
  FROM (
    SELECT val AS elem
    FROM jsonb_array_elements_text(s.accounts) AS val
    WHERE val !~* '(dolar\s*app|dollar\s*app|morse)'
    UNION
    SELECT 'Morse'
    UNION
    SELECT 'ARQ'
  ) t
);


-- =============================================================================
-- 8. FULL FINANCIAL LEDGER: ACCOUNTS, CREDIT CARDS, LOANS, RECURRING, FX,
--    WEBHOOKS, IDEMPOTENCY & SOFT-DELETE SUPPORT
-- =============================================================================
ALTER TABLE public.movements
  ADD COLUMN IF NOT EXISTS external_ref text,
  ADD COLUMN IF NOT EXISTS idempotency_key text,
  ADD COLUMN IF NOT EXISTS due_date date,
  ADD COLUMN IF NOT EXISTS installments jsonb,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz;

CREATE UNIQUE INDEX IF NOT EXISTS idx_movements_user_idempotency
  ON public.movements (user_id, idempotency_key)
  WHERE idempotency_key IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_movements_user_external_ref
  ON public.movements (user_id, external_ref)
  WHERE external_ref IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.accounts (
  id text NOT NULL,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  space_id text NOT NULL,
  name text NOT NULL,
  type text NOT NULL DEFAULT 'bank',
  currency text NOT NULL DEFAULT 'COP',
  balance numeric NOT NULL DEFAULT 0,
  balance_as_of date,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id)
);

ALTER TABLE public.accounts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "accounts_owner_all" ON public.accounts;
CREATE POLICY "accounts_owner_all" ON public.accounts
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.credit_cards (
  id text NOT NULL,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  space_id text NOT NULL,
  name text NOT NULL,
  credit_limit numeric NOT NULL DEFAULT 0,
  statement_balance numeric NOT NULL DEFAULT 0,
  current_balance numeric NOT NULL DEFAULT 0,
  cut_day int,
  due_day int,
  minimum_payment numeric NOT NULL DEFAULT 0,
  currency text NOT NULL DEFAULT 'COP',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id)
);

ALTER TABLE public.credit_cards ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "credit_cards_owner_all" ON public.credit_cards;
CREATE POLICY "credit_cards_owner_all" ON public.credit_cards
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.loans (
  id text NOT NULL,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  space_id text NOT NULL,
  name text NOT NULL,
  principal numeric NOT NULL,
  balance numeric NOT NULL,
  currency text NOT NULL DEFAULT 'COP',
  annual_rate numeric,
  term_months int,
  cuota numeric,
  first_due_date date,
  payment_day int,
  account text,
  paid_count int NOT NULL DEFAULT 0,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id)
);

ALTER TABLE public.loans ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "loans_owner_all" ON public.loans;
CREATE POLICY "loans_owner_all" ON public.loans
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.recurring_items (
  id text NOT NULL,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  space_id text NOT NULL,
  "desc" text NOT NULL,
  amount numeric NOT NULL,
  category text NOT NULL,
  account text,
  credit_card text,
  day int NOT NULL,
  active boolean NOT NULL DEFAULT true,
  last_paid_date date,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id)
);

ALTER TABLE public.recurring_items ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "recurring_items_owner_all" ON public.recurring_items;
CREATE POLICY "recurring_items_owner_all" ON public.recurring_items
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.fx_rates (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  rate_date date NOT NULL,
  base text NOT NULL,
  quote text NOT NULL,
  rate numeric NOT NULL,
  source text NOT NULL DEFAULT 'manual',
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, rate_date, base, quote)
);

ALTER TABLE public.fx_rates ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "fx_rates_owner_all" ON public.fx_rates;
CREATE POLICY "fx_rates_owner_all" ON public.fx_rates
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.webhooks (
  id text NOT NULL,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  url text NOT NULL,
  events jsonb NOT NULL DEFAULT '[]'::jsonb,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, id)
);

ALTER TABLE public.webhooks ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "webhooks_owner_all" ON public.webhooks;
CREATE POLICY "webhooks_owner_all" ON public.webhooks
  FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);


-- Allow incomplete loans (nullable schedule/account fields)
ALTER TABLE public.loans
  ALTER COLUMN term_months DROP NOT NULL,
  ALTER COLUMN cuota DROP NOT NULL,
  ALTER COLUMN first_due_date DROP NOT NULL,
  ALTER COLUMN payment_day DROP NOT NULL,
  ALTER COLUMN account DROP NOT NULL;

-- Persist billing cycle start day (e.g. 10 for 10th-to-9th cycle) on spaces
ALTER TABLE public.spaces
  ADD COLUMN IF NOT EXISTS cycle_start_day int;

-- =============================================================================
-- 9. FULL LEDGER CHECK CONSTRAINTS, POCKETS (annual_rate) & CARD APR
-- =============================================================================
ALTER TABLE public.movements
  DROP CONSTRAINT IF EXISTS movements_type_check;
ALTER TABLE public.movements
  ADD CONSTRAINT movements_type_check
  CHECK (type IN ('expense', 'income', 'saving', 'adjustment', 'transfer', 'card_payment', 'loan_payment'));

ALTER TABLE public.movements
  DROP CONSTRAINT IF EXISTS movements_status_check;
ALTER TABLE public.movements
  ADD CONSTRAINT movements_status_check
  CHECK (status IN ('paid', 'pending', 'planned', 'cancelled'));

ALTER TABLE public.accounts
  ADD COLUMN IF NOT EXISTS annual_rate numeric NULL;

ALTER TABLE public.credit_cards
  ADD COLUMN IF NOT EXISTS annual_rate numeric NULL;

-- Ensure optional account/card columns match API contract
ALTER TABLE public.accounts
  DROP CONSTRAINT IF EXISTS accounts_type_check;
ALTER TABLE public.accounts
  ADD CONSTRAINT accounts_type_check
  CHECK (type IN ('bank', 'savings', 'pocket', 'wallet', 'cash'));

-- Helpful partial indexes for non-deleted movement queries and sync
CREATE INDEX IF NOT EXISTS idx_movements_user_updated_at
  ON public.movements (user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_movements_user_active_date
  ON public.movements (user_id, space_id, date DESC)
  WHERE deleted_at IS NULL;
