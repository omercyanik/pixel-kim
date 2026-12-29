-- Piksel Kim? — 2-Phone Online Pass-and-Play (Room Code) Schema
-- Run this SQL once in your Supabase Dashboard -> SQL Editor.

create table if not exists public.game_rooms (
  room_code text primary key,
  set_id text not null,
  best_of int not null default 3,
  phase text not null default 'waitingForP2',
  turn int not null default 1,
  round_number int not null default 1,

  p1_name text not null default 'OYUNCU 1',
  p1_secret_id text,
  p1_score int not null default 0,
  p1_ready boolean not null default false,

  p2_name text,
  p2_secret_id text,
  p2_score int not null default 0,
  p2_ready boolean not null default false,

  pending_question text,
  pending_answer text,
  question_by int,
  question_history jsonb not null default '[]'::jsonb,

  last_guess_by int,
  last_guess_id text,
  round_winner int,
  round_summary text,

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Enable Realtime streaming for game_rooms
alter publication supabase_realtime add table public.game_rooms;

-- Row Level Security (MVP open room-code access; tighten with auth later if needed)
alter table public.game_rooms enable row level security;

create policy "Anyone can read rooms by code"
  on public.game_rooms for select
  using (true);

create policy "Anyone can create a room"
  on public.game_rooms for insert
  with check (true);

create policy "Anyone can update a room"
  on public.game_rooms for update
  using (true)
  with check (true);
