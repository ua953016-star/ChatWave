-- ============================================================
-- ChatWave — Standalone Supabase Schema (Phase 1: accounts + messaging)
-- Run this whole file once in your Supabase project's SQL Editor.
-- (Dashboard → SQL Editor → New query → paste this → Run)
-- ============================================================

-- 1. PROFILES ---------------------------------------------------
-- One row per signed-up user. Created automatically on signup (see trigger below).
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  chatwave_id text unique not null,
  display_name text not null,
  photo_url text,
  created_at timestamptz default now()
);

alter table public.profiles enable row level security;

create policy "profiles are viewable by any signed-in user"
  on public.profiles for select
  using (auth.role() = 'authenticated');

create policy "users can update their own profile"
  on public.profiles for update
  using (auth.uid() = id);

-- 2. AUTO-CREATE A PROFILE (with a unique 6-digit ChatWave ID) ON SIGNUP ---
create or replace function public.generate_chatwave_id()
returns text
language plpgsql
security definer
as $$
declare
  candidate text;
  taken boolean;
begin
  loop
    candidate := lpad(floor(random() * 900000 + 100000)::text, 6, '0');
    select exists(select 1 from public.profiles where chatwave_id = candidate) into taken;
    exit when not taken;
  end loop;
  return candidate;
end;
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
as $$
begin
  insert into public.profiles (id, chatwave_id, display_name)
  values (
    new.id,
    public.generate_chatwave_id(),
    coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email, '@', 1))
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- 3. CHATS (direct = 1:1, group = many) --------------------------
create table if not exists public.chats (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('direct', 'group')),
  name text,                      -- used for groups only
  created_by uuid references public.profiles(id),
  created_at timestamptz default now()
);

alter table public.chats enable row level security;

create policy "members can view their chats"
  on public.chats for select
  using (exists (
    select 1 from public.chat_members cm
    where cm.chat_id = chats.id and cm.user_id = auth.uid()
  ));

create policy "signed-in users can create chats"
  on public.chats for insert
  with check (auth.uid() = created_by);

-- 4. CHAT MEMBERS --------------------------------------------------
create table if not exists public.chat_members (
  chat_id uuid references public.chats(id) on delete cascade,
  user_id uuid references public.profiles(id) on delete cascade,
  role text default 'member',     -- 'owner' | 'admin' | 'member'
  joined_at timestamptz default now(),
  primary key (chat_id, user_id)
);

alter table public.chat_members enable row level security;

create policy "members can view membership of their chats"
  on public.chat_members for select
  using (exists (
    select 1 from public.chat_members cm2
    where cm2.chat_id = chat_members.chat_id and cm2.user_id = auth.uid()
  ));

create policy "a user can add themself, or an existing member can add others"
  on public.chat_members for insert
  with check (
    auth.uid() = user_id
    or exists (
      select 1 from public.chat_members cm3
      where cm3.chat_id = chat_members.chat_id and cm3.user_id = auth.uid()
    )
  );

create policy "members can leave a chat"
  on public.chat_members for delete
  using (auth.uid() = user_id);

-- 5. MESSAGES --------------------------------------------------------
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  chat_id uuid references public.chats(id) on delete cascade,
  sender_id uuid references public.profiles(id),
  content text not null,
  created_at timestamptz default now()
);

alter table public.messages enable row level security;

create policy "members can read messages in their chats"
  on public.messages for select
  using (exists (
    select 1 from public.chat_members cm
    where cm.chat_id = messages.chat_id and cm.user_id = auth.uid()
  ));

create policy "members can send messages in their chats"
  on public.messages for insert
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from public.chat_members cm
      where cm.chat_id = messages.chat_id and cm.user_id = auth.uid()
    )
  );

create policy "senders can delete their own messages"
  on public.messages for delete
  using (auth.uid() = sender_id);

-- 6. TURN REALTIME ON FOR THESE TABLES --------------------------------
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.chat_members;
alter publication supabase_realtime add table public.chats;

-- ============================================================
-- Done. Next: Project Settings → API → copy your Project URL
-- and anon public key into index.html (see SETUP.md).
-- ============================================================
