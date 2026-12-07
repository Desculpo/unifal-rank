-- Apply before deploying the matching site/index.html. No backfill.
begin;
alter table public.reviews
  add column publish_live boolean not null default false;

create function public.keep_review_publication_mode() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.publish_live is distinct from old.publish_live then
    raise exception 'Cannot change the publication mode of an existing review';
  end if;
  return new;
end; $$;
revoke all on function public.keep_review_publication_mode() from public, anon, authenticated;
create trigger keep_review_publication_mode
before update of publish_live on public.reviews
for each row execute function public.keep_review_publication_mode();

create index reviews_live_professor_idx on public.reviews(professor_id)
  where publish_live;

-- Original ranking and manual moderation remain available for older reviews.
-- Only verified members can read the new aggregate (same as the current live site).
create function public.public_rank_live()
returns table(id uuid, name text, campus text, course text, n bigint, score numeric, difficulty numeric, recommendation numeric)
language sql stable security definer set search_path = '' as $$
  with live as (
    select r.professor_id, count(*) as n,
      round(avg((r.didatica+r.clareza+r.avaliacoes+r.respeito+r.disponibilidade+r.organizacao)::numeric / 6),2) as score,
      round(avg(r.difficulty),2) as difficulty,
      round(100*avg(r.recommend::int),0) as recommendation
    from public.reviews r
    join public.members m on m.user_id = r.user_id
    join auth.users u on u.id = r.user_id and u.email_confirmed_at is not null
      and lower(u.email) ~ '^[^@[:space:]]+@sou[.]unifal-mg[.]edu[.]br$'
    where r.publish_live and (select public.is_verified_student())
    group by r.professor_id
  )
  select p.id, p.name, p.campus, p.course, coalesce(l.n,s.n,0),
    case when l.n is not null then l.score else s.score end,
    case when l.n is not null then l.difficulty else s.difficulty end,
    case when l.n is not null then l.recommendation else s.recommendation end
  from public.professors p
  left join live l on l.professor_id=p.id
  left join public.published_stats s on s.professor_id=p.id
  where p.active and (select public.is_verified_student());
$$;
revoke all on function public.public_rank_live() from public, anon, authenticated;
grant execute on function public.public_rank_live() to authenticated;
commit;
