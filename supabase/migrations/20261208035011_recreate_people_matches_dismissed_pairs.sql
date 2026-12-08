/*
# Recreate people, matches, and dismissed_pairs tables

1. Context
- A prior migration (drop_all_bolt_tables) dropped all tables from the public
  schema, leaving the database empty. This migration restores the schema the
  Matchmaking Dashboard app depends on. All data was lost with the drop; this
  recreates the structure only.

2. New Tables
- `public.people`: candidate records synced from Google Sheets.
  - id (uuid, primary key, default gen_random_uuid())
  - first_name / last_name / full_name (text)
  - email (text)
  - gender (text) — constrained to 'Man'/'Woman' (what the app writes) and
    legacy 'male'/'female' values
  - profile_photo_url, age, location, occupation (optional fields)
  - about_you, looking_for, preferences (jsonb, default {})
  - admin_notes, source_sheet, sheet_key (text)
  - is_deleted (boolean, default false) — soft delete flag
  - created_at / updated_at (timestamptz, default now())
- `public.matches`: pairing records between two candidates.
  - id (uuid, primary key, default gen_random_uuid())
  - person_1_id / person_2_id (uuid, FK -> people.id, ON DELETE CASCADE)
  - paired_at (timestamptz, default now())
  - exchanged_contact (boolean, default false)
  - outcome (text, check pending/worked_out/failed/manually_removed, default pending)
  - outcome_set_at (timestamptz, nullable)
  - notes (text, nullable)
- `public.dismissed_pairs`: potential matches the admin dismissed.
  - id (uuid, primary key, default gen_random_uuid())
  - person_a_id / person_b_id (uuid, FK -> people.id, ON DELETE CASCADE)
  - note (text, default '')
  - created_at (timestamptz, default now())
  - UNIQUE (person_a_id, person_b_id)

3. Security
- RLS enabled on all three tables.
- This app requires Google sign-in with a strict admin email whitelist enforced
  in the frontend; all data is intentionally shared among authenticated admins
  (no per-user ownership), so policies are scoped TO authenticated with USING (true).
- 4 separate CRUD policies per table (select/insert/update/delete).
- GRANT: SELECT/INSERT/UPDATE/DELETE on all three tables to authenticated.

4. Indexes
- people(email), people(gender), people(is_deleted), people(sheet_key)
- matches(person_1_id), matches(person_2_id), matches(outcome)
- dismissed_pairs(person_a_id), dismissed_pairs(person_b_id)
*/

CREATE TABLE IF NOT EXISTS public.people (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  first_name text,
  last_name text,
  full_name text,
  email text,
  gender text CONSTRAINT people_gender_check CHECK (gender IN ('Man','Woman','male','female')),
  profile_photo_url text,
  age integer,
  location text,
  occupation text,
  about_you jsonb DEFAULT '{}'::jsonb,
  looking_for jsonb DEFAULT '{}'::jsonb,
  preferences jsonb DEFAULT '{}'::jsonb,
  admin_notes text,
  source_sheet text,
  sheet_key text,
  is_deleted boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.people ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.people TO authenticated;

DROP POLICY IF EXISTS "select_people" ON public.people;
CREATE POLICY "select_people" ON public.people FOR SELECT
  TO authenticated USING (true);

DROP POLICY IF EXISTS "insert_people" ON public.people;
CREATE POLICY "insert_people" ON public.people FOR INSERT
  TO authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "update_people" ON public.people;
CREATE POLICY "update_people" ON public.people FOR UPDATE
  TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "delete_people" ON public.people;
CREATE POLICY "delete_people" ON public.people FOR DELETE
  TO authenticated USING (true);

CREATE INDEX IF NOT EXISTS people_email_idx ON public.people(email);
CREATE INDEX IF NOT EXISTS people_gender_idx ON public.people(gender);
CREATE INDEX IF NOT EXISTS people_is_deleted_idx ON public.people(is_deleted);
CREATE INDEX IF NOT EXISTS people_sheet_key_idx ON public.people(sheet_key);

CREATE TABLE IF NOT EXISTS public.matches (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  person_1_id uuid REFERENCES public.people(id) ON DELETE CASCADE,
  person_2_id uuid REFERENCES public.people(id) ON DELETE CASCADE,
  paired_at timestamptz NOT NULL DEFAULT now(),
  exchanged_contact boolean NOT NULL DEFAULT false,
  outcome text NOT NULL DEFAULT 'pending' CHECK (outcome IN ('pending','worked_out','failed','manually_removed')),
  outcome_set_at timestamptz,
  notes text
);

ALTER TABLE public.matches ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.matches TO authenticated;

DROP POLICY IF EXISTS "select_matches" ON public.matches;
CREATE POLICY "select_matches" ON public.matches FOR SELECT
  TO authenticated USING (true);

DROP POLICY IF EXISTS "insert_matches" ON public.matches;
CREATE POLICY "insert_matches" ON public.matches FOR INSERT
  TO authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "update_matches" ON public.matches;
CREATE POLICY "update_matches" ON public.matches FOR UPDATE
  TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "delete_matches" ON public.matches;
CREATE POLICY "delete_matches" ON public.matches FOR DELETE
  TO authenticated USING (true);

CREATE INDEX IF NOT EXISTS matches_person_1_idx ON public.matches(person_1_id);
CREATE INDEX IF NOT EXISTS matches_person_2_idx ON public.matches(person_2_id);
CREATE INDEX IF NOT EXISTS matches_outcome_idx ON public.matches(outcome);

CREATE TABLE IF NOT EXISTS public.dismissed_pairs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  person_a_id uuid NOT NULL REFERENCES public.people(id) ON DELETE CASCADE,
  person_b_id uuid NOT NULL REFERENCES public.people(id) ON DELETE CASCADE,
  note text DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (person_a_id, person_b_id)
);

ALTER TABLE public.dismissed_pairs ENABLE ROW LEVEL SECURITY;

GRANT SELECT, INSERT, DELETE ON public.dismissed_pairs TO authenticated;

DROP POLICY IF EXISTS "select_dismissed_pairs" ON public.dismissed_pairs;
CREATE POLICY "select_dismissed_pairs" ON public.dismissed_pairs FOR SELECT
  TO authenticated USING (true);

DROP POLICY IF EXISTS "insert_dismissed_pairs" ON public.dismissed_pairs;
CREATE POLICY "insert_dismissed_pairs" ON public.dismissed_pairs FOR INSERT
  TO authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "delete_dismissed_pairs" ON public.dismissed_pairs;
CREATE POLICY "delete_dismissed_pairs" ON public.dismissed_pairs FOR DELETE
  TO authenticated USING (true);

CREATE INDEX IF NOT EXISTS dismissed_pairs_a_idx ON public.dismissed_pairs(person_a_id);
CREATE INDEX IF NOT EXISTS dismissed_pairs_b_idx ON public.dismissed_pairs(person_b_id);
