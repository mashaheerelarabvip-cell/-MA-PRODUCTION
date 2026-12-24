-- Dedicated FREE project only. No public access or paid resources.
-- 6 MiB/object, 400 MiB total reserved capacity, 120 upload attempts/month,
-- 2 GiB attempted downloads/month (conservative to allow transfer overhead).
begin;

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('vip-reels-video','vip-reels-video',false,6291456,array['video/mp4'])
on conflict (id) do update set public=false,file_size_limit=6291456,allowed_mime_types=array['video/mp4'];

-- Restrictive policy prevents any future generic permissive policy from exposing this bucket.
drop policy if exists "VIP video gateway only" on storage.objects;
create policy "VIP video gateway only" on storage.objects as restrictive
for all to anon, authenticated
using (bucket_id <> 'vip-reels-video')
with check (bucket_id <> 'vip-reels-video');

create table if not exists public.vip_video_objects (
  post_id text primary key check (post_id ~ '^[A-Za-z0-9]{20}$'),
  owner_uid text not null check (owner_uid ~ '^[A-Za-z0-9_-]{1,128}$'),
  bytes integer not null check (bytes between 0 and 6291456),
  state text not null check (state in ('reserved','stored','deleting','deleted')),
  updated_at timestamptz not null default now(),
  check ((state='deleted' and bytes=0) or (state<>'deleted' and bytes>0))
);
create table if not exists public.vip_video_months (
  month date primary key,
  uploads integer not null default 0,
  download_bytes bigint not null default 0
);
create table if not exists public.vip_video_days (
  uid text not null,
  day date not null,
  uploads integer not null default 0,
  downloads integer not null default 0,
  primary key(uid,day)
);
alter table public.vip_video_objects enable row level security;
alter table public.vip_video_months enable row level security;
alter table public.vip_video_days enable row level security;
revoke all on public.vip_video_objects,public.vip_video_months,public.vip_video_days from public, anon, authenticated;

create or replace function public.vip_video_reserve(p_uid text,p_post text,p_bytes integer)
returns boolean language plpgsql security definer set search_path=pg_catalog as $$
declare
  d date := timezone('UTC',now())::date;
  m date := date_trunc('month',timezone('UTC',now()))::date;
begin
  if p_uid is null or p_uid !~ '^[A-Za-z0-9_-]{1,128}$' or p_post is null or p_post !~ '^[A-Za-z0-9]{20}$' or p_bytes is null or p_bytes not between 16 and 6291456 then return false; end if;
  perform pg_advisory_xact_lock(627813125);
  if exists(select 1 from public.vip_video_objects where post_id=p_post)
    or (select coalesce(sum(bytes),0) from public.vip_video_objects)+p_bytes>419430400
    or coalesce((select uploads from public.vip_video_months where month=m),0)>=120
    or coalesce((select uploads from public.vip_video_days where uid=p_uid and day=d),0)>=3
  then return false; end if;
  insert into public.vip_video_objects(post_id,owner_uid,bytes,state) values(p_post,p_uid,p_bytes,'reserved');
  insert into public.vip_video_months(month,uploads) values(m,1)
    on conflict(month) do update set uploads=vip_video_months.uploads+1;
  insert into public.vip_video_days(uid,day,uploads) values(p_uid,d,1)
    on conflict(uid,day) do update set uploads=vip_video_days.uploads+1;
  return true;
end $$;

create or replace function public.vip_video_commit_upload(p_post text,p_owner text)
returns boolean language plpgsql security definer set search_path=pg_catalog as $$
begin
  perform pg_advisory_xact_lock(627813125);
  update public.vip_video_objects set state='stored',updated_at=now()
    where post_id=p_post and owner_uid=p_owner and state='reserved';
  return found;
end $$;

create or replace function public.vip_video_allow_download(p_uid text,p_post text,p_owner text)
returns integer language plpgsql security definer set search_path=pg_catalog as $$
declare
  d date := timezone('UTC',now())::date;
  m date := date_trunc('month',timezone('UTC',now()))::date;
  n integer;
begin
  if p_uid is null or p_uid !~ '^[A-Za-z0-9_-]{1,128}$' then return 0; end if;
  perform pg_advisory_xact_lock(627813125);
  select bytes into n from public.vip_video_objects where post_id=p_post and owner_uid=p_owner and state='stored';
  if n is null or n<1
    or coalesce((select download_bytes from public.vip_video_months where month=m),0)+n>2147483648
    or coalesce((select downloads from public.vip_video_days where uid=p_uid and day=d),0)>=20
  then return 0; end if;
  insert into public.vip_video_months(month,download_bytes) values(m,n)
    on conflict(month) do update set download_bytes=vip_video_months.download_bytes+n;
  insert into public.vip_video_days(uid,day,downloads) values(p_uid,d,1)
    on conflict(uid,day) do update set downloads=vip_video_days.downloads+1;
  return n;
end $$;

-- A reserved/in-flight upload may never race with deleting and freeing quota.
-- Return 0 if absent/deleted, 1 if safe to remove, -1 while reserved.
create or replace function public.vip_video_begin_delete(p_post text,p_owner text)
returns integer language plpgsql security definer set search_path=pg_catalog as $$
declare s text;
begin
  perform pg_advisory_xact_lock(627813125);
  select state into s from public.vip_video_objects where post_id=p_post and owner_uid=p_owner;
  if s is null or s='deleted' then return 0; end if;
  if s='reserved' then return -1; end if;
  update public.vip_video_objects set state='deleting',updated_at=now()
    where post_id=p_post and owner_uid=p_owner and state in ('stored','deleting');
  return 1;
end $$;

-- Keep a zero-byte tombstone: a post ID cannot be re-used while a deletion retry exists.
create or replace function public.vip_video_release(p_post text,p_owner text)
returns boolean language plpgsql security definer set search_path=pg_catalog as $$
begin
  perform pg_advisory_xact_lock(627813125);
  update public.vip_video_objects set state='deleted',bytes=0,updated_at=now()
    where post_id=p_post and owner_uid=p_owner and state='deleting';
  return found;
end $$;

revoke all on function public.vip_video_reserve(text,text,integer),public.vip_video_commit_upload(text,text),
  public.vip_video_allow_download(text,text,text),public.vip_video_begin_delete(text,text),public.vip_video_release(text,text) from public,anon,authenticated;
grant execute on function public.vip_video_reserve(text,text,integer),public.vip_video_commit_upload(text,text),
  public.vip_video_allow_download(text,text,text),public.vip_video_begin_delete(text,text),public.vip_video_release(text,text) to service_role;
commit;
