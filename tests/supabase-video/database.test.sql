-- Disposable CI database only; NEVER run against the live Supabase project.
\set ON_ERROR_STOP on
do $$ begin if current_database() <> 'vip_reels_test' then raise exception 'Test database required'; end if; end $$;
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;
create schema storage;
create table storage.buckets(id text primary key, name text not null, public bool, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects(id bigint generated always as identity primary key, bucket_id text not null);
alter table storage.objects enable row level security;
grant usage on schema storage to anon, authenticated;
grant select, insert, update, delete on storage.objects to anon, authenticated;
grant usage, select on all sequences in schema storage to anon, authenticated;
-- A deliberately broad permissive fixture policy must not override the real restrictive policy.
create policy fixture_allow_all on storage.objects for all to anon, authenticated using (true) with check (true);
\ir ../../supabase/migrations/202612250001_private_vip_reels_video.sql

do $$
declare t text; f record;
begin
  if not exists (select 1 from storage.buckets where id='vip-reels-video' and not public and file_size_limit=6291456 and allowed_mime_types=array['video/mp4']) then raise exception 'bucket not private or wrong limits'; end if;
  foreach t in array array['vip_video_objects','vip_video_days','vip_video_months'] loop
    if not exists(select from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname=t and c.relrowsecurity) then raise exception 'RLS missing: %',t; end if;
    if has_table_privilege('anon','public.'||t,'SELECT,INSERT,UPDATE,DELETE') or has_table_privilege('authenticated','public.'||t,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'client table grant: %',t; end if;
  end loop;
  for f in select p.oid,p.proname,p.prosecdef,p.proconfig from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname like 'vip_video_%' loop
    if not f.prosecdef or not ('search_path=pg_catalog'=any(f.proconfig)) or has_function_privilege('anon',f.oid,'execute') or has_function_privilege('authenticated',f.oid,'execute') or not has_function_privilege('service_role',f.oid,'execute') then raise exception 'RPC exposure: %',f.proname; end if;
  end loop;
end $$;
insert into storage.objects(bucket_id) values('vip-reels-video'),('other');
set role anon;
do $$ begin
  if exists(select from storage.objects where bucket_id='vip-reels-video') then raise exception 'anon read leaked'; end if;
  begin insert into storage.objects(bucket_id) values('vip-reels-video'); raise exception 'anon wrote private bucket'; exception when insufficient_privilege then null; end;
end $$;
reset role;
set role authenticated;
do $$ begin
  if exists(select from storage.objects where bucket_id='vip-reels-video') then raise exception 'authenticated read leaked'; end if;
  begin insert into storage.objects(bucket_id) values('vip-reels-video'); raise exception 'authenticated wrote private bucket'; exception when insufficient_privilege then null; end;
  begin update storage.objects set bucket_id='vip-reels-video' where bucket_id='other'; raise exception 'authenticated moved into private bucket'; exception when insufficient_privilege then null; end;
end $$;
reset role;

begin;
do $$
declare p text := 'TestReels00000000001'; p2 text := 'TestReels00000000002'; p3 text := 'TestReels00000000003'; p4 text := 'TestReels00000000004'; u text := 'vip_ci_test'; i int;
begin
  if public.vip_video_reserve(u,p,6291457) then raise exception 'oversize'; end if;
  if not public.vip_video_reserve(u,p,1024) then raise exception 'reserve'; end if;
  if public.vip_video_reserve(u,p,1024) then raise exception 'duplicate'; end if;
  if public.vip_video_begin_delete(p,u) <> -1 then raise exception 'inflight delete'; end if;
  if public.vip_video_allow_download(u,p,u) <> 0 then raise exception 'download before commit'; end if;
  if public.vip_video_commit_upload(p,'wrong_owner') then raise exception 'wrong owner'; end if;
  if not public.vip_video_commit_upload(p,u) then raise exception 'commit upload'; end if;
  for i in 1..20 loop
    if public.vip_video_allow_download(u,p,u) <> 1024 then raise exception 'download quota early'; end if;
  end loop;
  if public.vip_video_allow_download(u,p,u) <> 0 then raise exception 'daily download quota'; end if;
  if not public.vip_video_reserve(u,p2,1024) or not public.vip_video_reserve(u,p3,1024) then raise exception 'reserve early'; end if;
  if public.vip_video_reserve(u,p4,1024) then raise exception 'daily upload quota'; end if;
  if public.vip_video_begin_delete(p,u) <> 1 then raise exception 'begin delete'; end if;
  if not public.vip_video_release(p,u) then raise exception 'release'; end if;
  if public.vip_video_allow_download('other',p,u) <> 0 then raise exception 'download deleted'; end if;
  if public.vip_video_reserve(u,p,1024) then raise exception 'tombstone reused'; end if;
  -- Use synthetic counters only in CI; no actual media or network traffic.
  update public.vip_video_months set uploads=120;
  if public.vip_video_reserve('other',p4,1024) then raise exception 'monthly upload cap'; end if;
  update public.vip_video_months set uploads=0,download_bytes=2147483648;
  if not public.vip_video_commit_upload(p2,u) then raise exception 'commit second'; end if;
  if public.vip_video_allow_download('other',p2,u) <> 0 then raise exception 'monthly download cap'; end if;
  update public.vip_video_months set download_bytes=0;
  insert into public.vip_video_objects(post_id,owner_uid,bytes,state)
    select 'Cap'||lpad(n::text,17,'0'),'fixture',6291456,'stored' from generate_series(1,66) as gs(n);
  if public.vip_video_reserve('other',p4,6291456) then raise exception 'reserved storage cap'; end if;
end $$;
rollback;
do $$ begin if exists(select from public.vip_video_objects) or exists(select from public.vip_video_days) or exists(select from public.vip_video_months) then raise exception 'test data persisted'; end if; end $$;
select 'Private bucket, client denial, quota limits, and rollback passed' as result;
