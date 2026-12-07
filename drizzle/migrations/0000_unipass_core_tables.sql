CREATE TYPE public.app_role AS ENUM ('student', 'organizer', 'admin', 'super_admin');

CREATE TABLE public.universities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE,
  name text NOT NULL,
  email_domains text[] NOT NULL DEFAULT '{}',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT universities_slug_format CHECK (slug ~ '^[a-z0-9-]+$'),
  CONSTRAINT universities_name_length CHECK (char_length(name) BETWEEN 2 AND 120)
);
GRANT SELECT ON public.universities TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.universities TO authenticated;
GRANT ALL ON public.universities TO service_role;
ALTER TABLE public.universities ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text NOT NULL UNIQUE,
  full_name text NOT NULL DEFAULT 'New member',
  student_id text,
  university_id uuid NOT NULL REFERENCES public.universities(id),
  profile_photo_path text,
  student_id_card_path text,
  society_name text,
  contact_name text,
  organizer_approved boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT profiles_name_length CHECK (char_length(full_name) BETWEEN 2 AND 100),
  CONSTRAINT profiles_student_id_length CHECK (student_id IS NULL OR char_length(student_id) BETWEEN 2 AND 60),
  CONSTRAINT profiles_society_length CHECK (society_name IS NULL OR char_length(society_name) BETWEEN 2 AND 120)
);
GRANT SELECT ON public.profiles TO authenticated;
GRANT UPDATE (full_name, student_id, university_id, profile_photo_path, student_id_card_path, society_name, contact_name) ON public.profiles TO authenticated;
GRANT ALL ON public.profiles TO service_role;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.user_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.app_role NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, role)
);
GRANT SELECT ON public.user_roles TO authenticated;
GRANT ALL ON public.user_roles TO service_role;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
GRANT USAGE ON TYPE public.app_role TO authenticated, service_role;

CREATE TABLE public.events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  university_id uuid NOT NULL REFERENCES public.universities(id),
  organizer_id uuid REFERENCES public.profiles(id),
  title text NOT NULL,
  description text NOT NULL DEFAULT '',
  category text NOT NULL,
  event_type text NOT NULL CHECK (event_type IN ('university-hosted', 'society-run', 'sponsored', 'external')),
  venue text NOT NULL,
  starts_at timestamptz NOT NULL,
  ends_at timestamptz NOT NULL,
  sales_cutoff_at timestamptz NOT NULL,
  cancellation_cutoff_at timestamptz NOT NULL,
  price_pkr numeric(10,2) NOT NULL DEFAULT 0 CHECK (price_pkr >= 0),
  capacity integer NOT NULL CHECK (capacity > 0),
  seats_sold integer NOT NULL DEFAULT 0 CHECK (seats_sold >= 0),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'cancelled')),
  image_url text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT events_time_order CHECK (ends_at > starts_at),
  CONSTRAINT events_capacity_not_oversold CHECK (seats_sold <= capacity),
  CONSTRAINT events_title_length CHECK (char_length(title) BETWEEN 3 AND 140)
);
GRANT SELECT ON public.events TO anon;
GRANT SELECT ON public.events TO authenticated;
GRANT INSERT (university_id, organizer_id, title, description, category, event_type, venue, starts_at, ends_at, sales_cutoff_at, cancellation_cutoff_at, price_pkr, capacity, status, image_url) ON public.events TO authenticated;
GRANT UPDATE (title, description, category, event_type, venue, starts_at, ends_at, sales_cutoff_at, cancellation_cutoff_at, price_pkr, capacity, status, image_url) ON public.events TO authenticated;
GRANT ALL ON public.events TO service_role;
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.tickets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES public.events(id),
  student_id uuid NOT NULL REFERENCES public.profiles(id),
  ticket_type text NOT NULL DEFAULT 'paid' CHECK (ticket_type IN ('paid', 'complimentary')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'checked_in', 'cancelled', 'refunded')),
  complimentary_reason text,
  issued_by uuid REFERENCES public.profiles(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  checked_in_at timestamptz,
  UNIQUE (event_id, student_id),
  CONSTRAINT tickets_complimentary_reason CHECK ((ticket_type = 'complimentary' AND complimentary_reason IS NOT NULL) OR ticket_type = 'paid')
);
GRANT SELECT ON public.tickets TO authenticated;
GRANT ALL ON public.tickets TO service_role;
ALTER TABLE public.tickets ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES public.events(id),
  ticket_id uuid REFERENCES public.tickets(id),
  student_id uuid NOT NULL REFERENCES public.profiles(id),
  transaction_type text NOT NULL CHECK (transaction_type IN ('payment', 'refund')),
  payment_method text CHECK (payment_method IS NULL OR payment_method IN ('jazzcash', 'easypaisa', 'card')),
  provider text NOT NULL DEFAULT 'sandbox',
  amount_pkr numeric(10,2) NOT NULL CHECK (amount_pkr >= 0),
  status text NOT NULL CHECK (status IN ('pending', 'succeeded', 'failed')),
  reference text NOT NULL UNIQUE,
  detail text,
  created_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz
);
GRANT SELECT ON public.transactions TO authenticated;
GRANT ALL ON public.transactions TO service_role;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.refunds (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES public.events(id),
  ticket_id uuid NOT NULL UNIQUE REFERENCES public.tickets(id),
  student_id uuid NOT NULL REFERENCES public.profiles(id),
  amount_pkr numeric(10,2) NOT NULL CHECK (amount_pkr > 0),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'failed')),
  requested_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz,
  reference text NOT NULL UNIQUE
);
GRANT SELECT ON public.refunds TO authenticated;
GRANT ALL ON public.refunds TO service_role;
ALTER TABLE public.refunds ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.attendance (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES public.events(id),
  ticket_id uuid NOT NULL UNIQUE REFERENCES public.tickets(id),
  student_id uuid NOT NULL REFERENCES public.profiles(id),
  scanned_by uuid NOT NULL REFERENCES public.profiles(id),
  scanned_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.attendance TO authenticated;
GRANT ALL ON public.attendance TO service_role;
ALTER TABLE public.attendance ENABLE ROW LEVEL SECURITY;

CREATE TABLE public.event_feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES public.events(id),
  ticket_id uuid NOT NULL UNIQUE REFERENCES public.tickets(id),
  student_id uuid NOT NULL REFERENCES public.profiles(id),
  vibe_rating integer NOT NULL CHECK (vibe_rating BETWEEN 1 AND 5),
  ambience_rating integer NOT NULL CHECK (ambience_rating BETWEEN 1 AND 5),
  improvements text NOT NULL DEFAULT '' CHECK (char_length(improvements) <= 1000),
  created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT ON public.event_feedback TO authenticated;
GRANT ALL ON public.event_feedback TO service_role;
ALTER TABLE public.event_feedback ENABLE ROW LEVEL SECURITY;

CREATE INDEX events_university_status_start_idx ON public.events (university_id, status, starts_at);
CREATE INDEX tickets_student_created_idx ON public.tickets (student_id, created_at DESC);
CREATE INDEX transactions_student_created_idx ON public.transactions (student_id, created_at DESC);
CREATE INDEX attendance_event_scanned_idx ON public.attendance (event_id, scanned_at DESC);
CREATE INDEX event_feedback_event_created_idx ON public.event_feedback (event_id, created_at DESC);

INSERT INTO public.universities (slug, name, email_domains) VALUES
  ('szabist', 'SZABIST', ARRAY['szabist.edu.pk']),
  ('iba', 'IBA Karachi', ARRAY['iba.edu.pk', 'khi.iba.edu.pk']),
  ('iobm', 'IoBM', ARRAY['iobm.edu.pk']);

INSERT INTO public.events (university_id, title, description, category, event_type, venue, starts_at, ends_at, sales_cutoff_at, cancellation_cutoff_at, price_pkr, capacity, seats_sold, status)
SELECT u.id, seed.title, seed.description, seed.category, seed.event_type, seed.venue,
  now() + seed.start_offset, now() + seed.end_offset, now() + seed.start_offset,
  now() + seed.cancel_offset, seed.price_pkr, seed.capacity, seed.seats_sold, 'published'
FROM (VALUES
  ('szabist', 'Pulse: Campus Nights', 'An open-air evening of live music, food stalls, and student performances.', 'Music', 'society-run', 'SZABIST Auditorium, Karachi', interval '14 days', interval '14 days 4 hours', interval '7 days', 1800::numeric, 320, 186),
  ('iba', 'The Next Chapter', 'A practical forum for founders, designers, and the next generation of builders.', 'Talks', 'university-hosted', 'IBA Main Campus, Karachi', interval '22 days', interval '22 days 6 hours', interval '12 days', 900::numeric, 240, 98),
  ('iobm', 'Creekside Creative Market', 'A day of independent makers, workshops, and local creative collectives.', 'Arts', 'sponsored', 'IoBM Creek Campus, Karachi', interval '35 days', interval '35 days 7 hours', interval '24 days', 500::numeric, 180, 62)
) AS seed(slug, title, description, category, event_type, venue, start_offset, end_offset, cancel_offset, price_pkr, capacity, seats_sold)
JOIN public.universities u ON u.slug = seed.slug;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'events'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.events;
  END IF;
END;
$$;