-- LendLedger cloud storage setup for Supabase.
--
-- 1. Create a free project at https://supabase.com.
-- 2. Open SQL Editor, paste this whole file and click Run.
-- 3. Project Settings -> API: copy the Project URL and the "anon public" key into the
--    CONFIG block at the top of the <script> in index.html.
-- 4. Authentication -> URL Configuration: set Site URL to your GitHub Pages address
--    (for example https://<user>.github.io/<repo>/) and add the same address to "Redirect URLs"
--    (no wildcards). The "Forgot
--    password?" email link only works for addresses on that allow-list.
-- 5. Authentication -> Providers -> Email: keep "Confirm email" on (recommended), or turn it off
--    if you want instant sign-up while testing.
-- 6. (Optional) "Continue with Google" button:
--    a. Google Cloud Console (console.cloud.google.com) -> APIs & Services -> OAuth consent screen:
--       configure it (External), then Credentials -> Create credentials -> OAuth client ID ->
--       type "Web application".
--    b. Under "Authorised redirect URIs" add the callback shown in Supabase at
--       Authentication -> Providers -> Google (https://<project-ref>.supabase.co/auth/v1/callback).
--    c. Copy the Google Client ID and Client secret into that Supabase Google provider, enable it, save.
--    d. Make sure your GitHub Pages address is in Authentication -> URL Configuration -> Redirect URLs (step 4).
--    The Google secret stays in Supabase; it never goes in the page.
--
-- Never put the "service_role" key in the page; only the anon key is safe to publish.

create table if not exists public.loans (
  user_id    uuid        not null default auth.uid() references auth.users (id) on delete cascade,
  id         text        not null,
  data       jsonb       not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, id)
);

alter table public.loans enable row level security;

-- Newer Supabase projects do not grant table access to the API roles automatically.
grant select, insert, update, delete on public.loans to authenticated;

drop policy if exists "loans: owner full access" on public.loans;
create policy "loans: owner full access" on public.loans
  for all to authenticated
  using      (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- Keep updated_at current on every change.
create or replace function public.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end $$;

drop trigger if exists loans_touch on public.loans;
create trigger loans_touch before update on public.loans
  for each row execute function public.touch_updated_at();

-- Limits enforced on the server too: at most 20 loans per user, and at most 50 entries
-- (payments + additional amounts) per loan. Safe to run again on an existing project.
create or replace function public.enforce_loan_limits() returns trigger
language plpgsql set search_path = '' as $$
begin
  if jsonb_typeof(new.data) <> 'object' then
    raise exception 'Invalid loan data' using errcode = 'check_violation';
  end if;
  if pg_column_size(new.data) > 65536 then
    raise exception 'Loan data too large (max 64 KB per loan)' using errcode = 'check_violation';
  end if;
  if tg_op = 'INSERT' then
    -- Serialize inserts per user so concurrent requests cannot overshoot the limit.
    perform pg_advisory_xact_lock(hashtextextended(new.user_id::text, 0));
    if (select count(*) from public.loans where user_id = new.user_id and id <> new.id) >= 20 then
      raise exception 'Loan limit reached: up to 20 loans per user' using errcode = 'check_violation';
    end if;
  end if;
  if coalesce(jsonb_array_length(case when jsonb_typeof(new.data->'payments') = 'array' then new.data->'payments' end), 0)
   + coalesce(jsonb_array_length(case when jsonb_typeof(new.data->'topUps') = 'array' then new.data->'topUps' end), 0) > 50 then
    raise exception 'Entry limit reached: up to 50 payments and additional amounts per loan' using errcode = 'check_violation';
  end if;
  return new;
end $$;

drop trigger if exists loans_limits on public.loans;
create trigger loans_limits before insert or update on public.loans
  for each row execute function public.enforce_loan_limits();
