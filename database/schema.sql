-- Execute em um projeto Supabase NOVO. Não execute em banco existente sem revisão.
create table public.professors (
 id uuid primary key default gen_random_uuid(),
 name text not null check (char_length(name) between 3 and 150),
 campus text not null check (campus in ('Poços de Caldas','Alfenas','Varginha')),
 course text not null,
 active boolean not null default false,
 unique (name,campus)
);
create table public.reviews (
 professor_id uuid not null references public.professors(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 didatica smallint not null check (didatica between 1 and 5),
 clareza smallint not null check (clareza between 1 and 5),
 avaliacoes smallint not null check (avaliacoes between 1 and 5),
 respeito smallint not null check (respeito between 1 and 5),
 disponibilidade smallint not null check (disponibilidade between 1 and 5),
 organizacao smallint not null check (organizacao between 1 and 5),
 difficulty smallint check (difficulty between 1 and 5),
 student_course text not null check (student_course in ('BICT','Engenharia de Minas','Engenharia Química','Engenharia Civil','Engenharia Ambiental','Engenharia de Produção','Gestão Ambiental e Sustentabilidade (EAD)')),
 subject text not null check (char_length(trim(subject)) between 1 and 100),
 semester text not null check (semester ~ '^(20[0-9]{2}/[12]|Anterior)$'),
 recommend boolean not null,
 attested boolean not null check (attested),
 primary key (professor_id,user_id)
);
alter table public.professors enable row level security;
alter table public.reviews enable row level security;
revoke all on public.professors, public.reviews from anon, authenticated;
grant select, insert, update, delete on public.reviews to authenticated;
-- Check current confirmed identity in auth.users, not user-editable metadata.
create function public.is_verified_student() returns boolean
language sql stable security definer set search_path = '' as $$
 select exists(select 1 from auth.users u where u.id=auth.uid()
 and u.email_confirmed_at is not null and lower(u.email) ~ '^[^@[:space:]]+@sou[.]unifal-mg[.]edu[.]br$');
$$;
revoke all on function public.is_verified_student() from public;
grant execute on function public.is_verified_student() to authenticated;
create function public.active_professor(p uuid) returns boolean
language sql stable security definer set search_path = '' as $$
 select exists(select 1 from public.professors where id=p and active);
$$;
revoke all on function public.active_professor(uuid) from public;
grant execute on function public.active_professor(uuid) to authenticated;
create policy own_read on public.reviews for select to authenticated using (user_id=auth.uid());
create policy own_insert on public.reviews for insert to authenticated with check (user_id=auth.uid() and public.is_verified_student() and public.active_professor(professor_id));
create policy own_update on public.reviews for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid() and public.is_verified_student() and public.active_professor(professor_id));
create policy own_delete on public.reviews for delete to authenticated using (user_id=auth.uid());
-- Publicação por lotes: somente administrador. Nenhum acesso direto aos votos brutos.
create table public.published_stats (
 professor_id uuid primary key references public.professors(id) on delete cascade,
 n bigint not null check(n>=10), score numeric not null, difficulty numeric,
 recommendation numeric, published_at timestamptz not null default now()
);
alter table public.published_stats enable row level security;
revoke all on public.published_stats from anon, authenticated;
create function public.publish_rank() returns void
language plpgsql security definer set search_path = '' as $$
begin
 delete from public.published_stats;
 insert into public.published_stats(professor_id,n,score,difficulty,recommendation)
 select p.id,count(r.user_id),round(avg((r.didatica+r.clareza+r.avaliacoes+r.respeito+r.disponibilidade+r.organizacao)::numeric/6),2),
 case when count(r.difficulty)>=10 then round(avg(r.difficulty),2) end,
 round(100*avg(r.recommend::int),0)
 from public.professors p join public.reviews r on r.professor_id=p.id
 join auth.users u on u.id=r.user_id and u.email_confirmed_at is not null and lower(u.email) ~ '^[^@[:space:]]+@sou[.]unifal-mg[.]edu[.]br$'
 where p.active group by p.id having count(r.user_id)>=10;
end; $$;
revoke all on function public.publish_rank() from public, anon, authenticated;
create function public.public_rank() returns table(id uuid,name text,campus text,course text,n bigint,score numeric,difficulty numeric,recommendation numeric)
language sql stable security definer set search_path = '' as $$
 select p.id,p.name,p.campus,p.course,coalesce(s.n,0),s.score,s.difficulty,s.recommendation
 from public.professors p left join public.published_stats s on s.professor_id=p.id where p.active;
$$;
revoke all on function public.public_rank() from public;
grant execute on function public.public_rank() to anon, authenticated;
-- Hook de cadastro: habilitar manualmente no painel Authentication > Hooks.
create function public.restrict_student_signup(event jsonb) returns jsonb
language plpgsql set search_path = '' as $$
begin
 if coalesce(lower(event->'user'->>'email'),'') !~ '^[^@[:space:]]+@sou[.]unifal-mg[.]edu[.]br$' then
  return jsonb_build_object('error',jsonb_build_object('http_code',403,'message','Use o e-mail institucional de estudante.'));
 end if;
 return '{}'::jsonb;
end; $$;
revoke all on function public.restrict_student_signup(jsonb) from public, anon, authenticated;
grant execute on function public.restrict_student_signup(jsonb) to supabase_auth_admin;
