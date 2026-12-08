-- SkillSwap database schema for Supabase (Postgres).
-- Already applied to project nzudfkphasjofamdzlkf as migration "skillswap_schema".
-- To set up a new project: Supabase Dashboard > SQL Editor > paste this file > Run.

-- ============================================================ profiles
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '' check (char_length(name) <= 80),
  email text not null default '',
  department text not null default '' check (char_length(department) <= 80),
  bio text not null default '' check (char_length(bio) <= 500),
  teach_skills text[] not null default '{}' check (cardinality(teach_skills) <= 15),
  learn_skills text[] not null default '{}' check (cardinality(learn_skills) <= 15),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

create policy "profiles readable by signed-in users" on public.profiles
  for select to authenticated using (true);
create policy "insert own profile" on public.profiles
  for insert to authenticated with check ((select auth.uid()) = id);
create policy "update own profile" on public.profiles
  for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- Create a profile row automatically when someone signs up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, name, email)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', ''), coalesce(new.email, ''))
  on conflict (id) do nothing;
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================ requests
create table public.requests (
  id uuid primary key default gen_random_uuid(),
  from_id uuid not null references public.profiles(id) on delete cascade,
  from_name text not null default '',
  to_id uuid not null references public.profiles(id) on delete cascade,
  to_name text not null default '',
  offer_skill text not null,
  want_skill text not null,
  message text not null default '' check (char_length(message) <= 300),
  status text not null default 'pending' check (status in ('pending','accepted','rejected','completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (from_id <> to_id)
);
create index requests_from_idx on public.requests(from_id);
create index requests_to_idx on public.requests(to_id);
-- At most one pending request from A to B.
create unique index requests_one_pending on public.requests(from_id, to_id) where status = 'pending';
alter table public.requests enable row level security;

create policy "parties read requests" on public.requests
  for select to authenticated using ((select auth.uid()) in (from_id, to_id));
create policy "send request as self" on public.requests
  for insert to authenticated with check ((select auth.uid()) = from_id and status = 'pending');
create policy "parties update requests" on public.requests
  for update to authenticated using ((select auth.uid()) in (from_id, to_id));
create policy "sender withdraws pending" on public.requests
  for delete to authenticated using ((select auth.uid()) = from_id and status = 'pending');

-- Only allowed status changes; the parties and skills never change.
create or replace function public.check_request_update()
returns trigger language plpgsql set search_path = '' as $$
declare me uuid := auth.uid();
begin
  if new.from_id <> old.from_id or new.to_id <> old.to_id
     or new.offer_skill <> old.offer_skill or new.want_skill <> old.want_skill then
    raise exception 'request parties and skills cannot change';
  end if;
  if new.status <> old.status and me is not null then
    if not (
      (old.status = 'pending' and new.status in ('accepted','rejected') and me = old.to_id)
      or (old.status = 'accepted' and new.status = 'completed')
    ) then
      raise exception 'status change % -> % not allowed', old.status, new.status;
    end if;
  end if;
  new.updated_at := now();
  return new;
end $$;
create trigger requests_before_update before update on public.requests
  for each row execute function public.check_request_update();

-- ============================================================ chats
create table public.chats (
  id text primary key,                 -- '<smaller uuid>_<larger uuid>'
  user_a uuid not null references public.profiles(id) on delete cascade,
  user_b uuid not null references public.profiles(id) on delete cascade,
  participant_names jsonb not null default '{}',
  last_message text not null default '',
  last_sender_id uuid,
  request_id uuid references public.requests(id) on delete set null,
  updated_at timestamptz not null default now(),
  check (user_a < user_b)
);
create index chats_a_idx on public.chats(user_a);
create index chats_b_idx on public.chats(user_b);
alter table public.chats enable row level security;
create policy "participants read chats" on public.chats
  for select to authenticated using ((select auth.uid()) in (user_a, user_b));

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  chat_id text not null references public.chats(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index messages_chat_idx on public.messages(chat_id, created_at desc);
create index messages_sender_idx on public.messages(sender_id);
alter table public.messages enable row level security;

create policy "participants read messages" on public.messages
  for select to authenticated using (exists (
    select 1 from public.chats c where c.id = chat_id and (select auth.uid()) in (c.user_a, c.user_b)));
create policy "participants send messages" on public.messages
  for insert to authenticated with check (
    sender_id = (select auth.uid()) and exists (
      select 1 from public.chats c where c.id = chat_id and (select auth.uid()) in (c.user_a, c.user_b)));

-- Keep the chat preview current.
create or replace function public.touch_chat()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.chats set last_message = new.text, last_sender_id = new.sender_id, updated_at = new.created_at
  where id = new.chat_id;
  return new;
end $$;
create trigger messages_after_insert after insert on public.messages
  for each row execute function public.touch_chat();

-- Accept a request: mark accepted, open (or reuse) the chat, post a greeting.
create or replace function public.accept_request(p_request_id uuid)
returns text language plpgsql security definer set search_path = '' as $$
declare
  r public.requests;
  me uuid := auth.uid();
  a uuid; b uuid; cid text; greeting text;
begin
  select * into r from public.requests where id = p_request_id for update;
  if r.id is null then raise exception 'request not found'; end if;
  if r.to_id <> me then raise exception 'only the receiver can accept'; end if;
  if r.status <> 'pending' then raise exception 'request is not pending'; end if;

  update public.requests set status = 'accepted' where id = r.id;

  a := least(r.from_id, r.to_id); b := greatest(r.from_id, r.to_id);
  cid := a::text || '_' || b::text;
  greeting := 'Exchange accepted: ' || r.offer_skill || ' ⇄ ' || r.want_skill || '. Let''s plan a session!';

  insert into public.chats (id, user_a, user_b, participant_names, request_id)
  values (cid, a, b, jsonb_build_object(r.from_id::text, r.from_name, r.to_id::text, r.to_name), r.id)
  on conflict (id) do update set participant_names = excluded.participant_names, request_id = excluded.request_id;

  insert into public.messages (chat_id, sender_id, text) values (cid, me, greeting);
  return cid;
end $$;
revoke execute on function public.accept_request(uuid) from public, anon;
grant execute on function public.accept_request(uuid) to authenticated;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.touch_chat() from public, anon, authenticated;

-- ============================================================ realtime
alter publication supabase_realtime add table public.profiles, public.requests, public.chats, public.messages;
alter table public.requests replica identity full;

-- ============================================================ table access
-- Newer Supabase projects don't grant table access to API roles by default.
-- RLS policies above still decide which rows each student sees.
grant usage on schema public to authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.requests to authenticated;
grant select on public.chats to authenticated;
grant select, insert on public.messages to authenticated;
