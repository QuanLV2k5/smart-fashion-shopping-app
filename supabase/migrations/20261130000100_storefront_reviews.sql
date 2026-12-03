-- Store merchandising, delivered-order UX, immutable moderated reviews and safe reorder.
begin;
alter table public.products add column new_arrival_until timestamptz;
alter table public.products alter column new_arrival_until set default (now()+interval '14 days');
-- Curated demo arrivals requested by the shop owner; original creation dates stay intact.
update public.products set new_arrival_until=now()+interval '14 days'
where code in ('SF14','SF16','SF19','SF23','SF31','SF35') and deleted_at is null;
alter table public.product_reviews
  add column moderation_status text not null default 'pending' check(moderation_status in ('pending','approved','rejected')),
  add column moderation_version integer not null default 0,
  add column moderation_note text not null default '' check(length(moderation_note)<=500),
  add column moderated_at timestamptz,
  add column moderated_by uuid references auth.users(id) on delete set null;
create index product_reviews_moderation_idx on public.product_reviews(moderation_status,created_at desc,id);
create table private.review_moderation_events (
  id uuid primary key default gen_random_uuid(),review_id uuid not null references public.product_reviews(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,from_status text not null,to_status text not null,
  note text not null,created_at timestamptz not null default clock_timestamp()
);
alter table private.review_moderation_events enable row level security;
revoke all on private.review_moderation_events from public,anon,authenticated;

create or replace function public.get_product_reviews(p_product_id uuid,p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare own_id uuid:=auth.uid(); purchased boolean; visible boolean; own_review jsonb; product_name text;
begin
  perform private.check_app_access();
  if p_product_id is null or p_offset is null or p_offset<0 or p_offset>100000 then
    raise exception using errcode='PT400',message='SF_INVALID_INPUT'; end if;
  purchased:=private.completed_purchase(own_id,p_product_id);
  select p.name,p.is_visible and c.is_active and p.deleted_at is null and c.deleted_at is null
    into product_name,visible from public.products p join public.categories c on c.id=p.category_id where p.id=p_product_id;
  if product_name is null or not (visible or purchased or private.is_admin()) then
    raise exception using errcode='PT404',message='SF_PRODUCT_UNAVAILABLE'; end if;
  select jsonb_build_object('id',r.id,'rating',r.rating,'body',r.body,'created_at',r.created_at,
    'moderation_status',r.moderation_status,'moderation_note',r.moderation_note) into own_review
    from public.product_reviews r where r.user_id=own_id and r.product_id=p_product_id;
  return (with matches as (
    select r.id,r.rating,r.body,r.created_at,'Người mua hàng'::text as author_name,
      r.moderation_status from public.product_reviews r
    where r.product_id=p_product_id and r.moderation_status='approved'
  ), page as (select * from matches order by created_at desc,id limit 20 offset p_offset)
  select jsonb_build_object('product_name',product_name,'can_review',purchased and own_review is null,
    'my_review',own_review,'orders_ready',true,
    'count',(select count(*) from matches),'average',coalesce((select round(avg(rating),1) from matches),0),
    'items',coalesce((select jsonb_agg(to_jsonb(page) order by created_at desc,id) from page),'[]'::jsonb),
    'has_more',(select count(*) from matches)>p_offset+20));
end $$;

create or replace function public.submit_product_review(p_product_id uuid,p_rating integer,p_body text) returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=private.require_active_account(); inserted_id uuid; existing public.product_reviews%rowtype;
begin
  if p_product_id is null or p_rating is null or p_rating not between 1 and 5 or p_body is null or length(trim(p_body))>1000 then
    raise exception using errcode='PT400',message='SF_INVALID_REVIEW'; end if;
  if not private.completed_purchase(caller,p_product_id) then
    raise exception using errcode='PT403',message='SF_REVIEW_PURCHASE_REQUIRED'; end if;
  insert into public.product_reviews(user_id,product_id,rating,body) values(caller,p_product_id,p_rating,trim(p_body))
    on conflict(user_id,product_id) do nothing returning id into inserted_id;
  if inserted_id is not null then return; end if;
  select * into existing from public.product_reviews where user_id=caller and product_id=p_product_id for share;
  -- Identical retries after a lost response are harmless; the original review is immutable.
  if existing.rating=p_rating and existing.body=trim(p_body) then return; end if;
  raise exception using errcode='PT409',message='SF_REVIEW_ALREADY_SUBMITTED';
end $$;

create function public.list_admin_reviews(p_status text default 'pending',p_offset integer default 0) returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
  perform private.require_active_account();
  if not private.is_admin() then raise exception using errcode='PT403',message='SF_FORBIDDEN'; end if;
  if p_status is null or p_status not in ('all','pending','approved','rejected') or p_offset is null or p_offset<0 or p_offset>100000 then
    raise exception using errcode='PT400',message='SF_INVALID_INPUT'; end if;
  return (with matches as (
    select r.id,r.product_id,p.name as product_name,coalesce(nullif(trim(u.full_name),''),'Người mua hàng') as author_name,
      r.rating,r.body,r.created_at,r.moderation_status,r.moderation_version,r.moderation_note
    from public.product_reviews r join public.products p on p.id=r.product_id
    left join public.profiles u on u.id=r.user_id where p_status='all' or r.moderation_status=p_status
  ), page as (select * from matches order by created_at desc,id limit 20 offset p_offset)
  select jsonb_build_object('items',coalesce((select jsonb_agg(to_jsonb(page) order by created_at desc,id) from page),'[]'::jsonb),
    'has_more',(select count(*) from matches)>p_offset+20,
    'pending_count',(select count(*) from public.product_reviews where moderation_status='pending')));
end $$;

create function public.moderate_product_review(p_review_id uuid,p_status text,p_expected_version integer,p_note text default '') returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=private.require_active_account(); target public.product_reviews%rowtype;
begin
  if not private.is_admin() then raise exception using errcode='PT403',message='SF_FORBIDDEN'; end if;
  if p_review_id is null or p_status is null or p_status not in ('approved','rejected') or p_expected_version is null
    or p_note is null or length(trim(p_note))>500 then raise exception using errcode='PT400',message='SF_INVALID_INPUT'; end if;
  select * into target from public.product_reviews where id=p_review_id for update;
  if not found then raise exception using errcode='PT404',message='SF_REVIEW_NOT_FOUND'; end if;
  if target.moderation_status=p_status and target.moderation_version=p_expected_version+1 and target.moderation_note=trim(p_note) then return; end if;
  if target.moderation_version<>p_expected_version then raise exception using errcode='PT409',message='SF_REVIEW_VERSION_CONFLICT'; end if;
  update public.product_reviews set moderation_status=p_status,moderation_version=moderation_version+1,
    moderation_note=trim(p_note),moderated_at=clock_timestamp(),moderated_by=caller where id=p_review_id;
  insert into private.review_moderation_events(review_id,actor_id,from_status,to_status,note)
    values(p_review_id,caller,target.moderation_status,p_status,trim(p_note));
end $$;

create or replace function private.orders_page(p_caller uuid, p_admin boolean, p_filter text, p_limit integer, p_cursor jsonb)
returns jsonb language plpgsql stable set search_path = '' as $$
declare
  cursor_at timestamptz;
  cursor_id uuid;
begin
  if p_filter is null or p_limit is null or p_limit not between 1 and 50
     or not (p_filter in ('all','processing','shipping','completed','cancelled')
       or (p_admin and p_filter in ('pending','confirmed','shipping'))) then
    raise exception using errcode = 'PT400', message = 'SF_INVALID_FILTER';
  end if;
  if p_cursor is not null then
    if jsonb_typeof(p_cursor) <> 'object' or
       jsonb_typeof(p_cursor->'created_at') is distinct from 'string' or
       jsonb_typeof(p_cursor->'id') is distinct from 'string' then
      raise exception using errcode = 'PT400', message = 'SF_INVALID_FILTER';
    end if;
    begin
      cursor_at := (p_cursor->>'created_at')::timestamptz;
      cursor_id := (p_cursor->>'id')::uuid;
    exception when invalid_text_representation or invalid_datetime_format or datetime_field_overflow then
      raise exception using errcode = 'PT400', message = 'SF_INVALID_FILTER';
    end;
    if not isfinite(cursor_at) then
      raise exception using errcode = 'PT400', message = 'SF_INVALID_FILTER';
    end if;
  end if;

  return (
    with candidates as (
      select o.id, o.order_number, o.status, o.version, o.created_at, o.total_vnd, o.currency, o.payment_method
      from public.orders o
      where (p_admin or o.user_id = p_caller)
        and (p_filter = 'all' or o.status = p_filter
          or (p_filter = 'processing' and o.status in ('pending','confirmed')))
        and (cursor_id is null or (o.created_at, o.id) < (cursor_at, cursor_id))
      order by o.created_at desc, o.id desc
      limit p_limit + 1
    ), page as (
      select c.*, lines.distinct_line_count, lines.total_quantity, lines.product_names
      from (select * from candidates order by created_at desc, id desc limit p_limit) c
      cross join lateral (
        select count(*) as distinct_line_count, sum(i.quantity) as total_quantity,
          coalesce(jsonb_agg(i.product_name order by i.line_no) filter (where i.line_no <= 3), '[]'::jsonb)
            as product_names
        from public.order_items i where i.order_id = c.id
      ) lines
    )
    select jsonb_build_object('items', (select coalesce(jsonb_agg(to_jsonb(page)
      order by created_at desc, id desc), '[]'::jsonb) from page),
      'next_cursor', case when (select count(*) from candidates) > p_limit then
        (select jsonb_build_object('created_at', created_at, 'id', id)
          from page order by created_at, id limit 1)
      end)
  );
end;
$$;


create function private.enrich_order_page(p_page jsonb) returns jsonb
language sql stable set search_path='' as $$
  select jsonb_set(p_page,'{items}',coalesce((select jsonb_agg(item || jsonb_build_object('products',
    (select coalesce(jsonb_agg(jsonb_build_object('product_id',i.product_id,'product_code',i.product_code,
      'product_name',i.product_name,'size',i.size,'color',i.color,'quantity',i.quantity,'line_total_vnd',i.line_total_vnd,
      'image_paths',i.image_paths,'review_status',r.moderation_status) order by i.line_no),'[]'::jsonb)
     from public.order_items i left join public.product_reviews r on r.product_id=i.product_id and r.user_id=auth.uid()
     where i.order_id=(item->>'id')::uuid)) order by position) from jsonb_array_elements(p_page->'items') with ordinality as entries(item,position)),'[]'::jsonb))
$$;
revoke all on function private.enrich_order_page(jsonb) from public,anon,authenticated;
create or replace function public.list_my_orders(p_filter text default 'all',p_limit integer default 20,p_cursor jsonb default null) returns jsonb
language sql stable security definer set search_path='' as $$
  select private.enrich_order_page(private.orders_page(private.orders_caller(),false,p_filter,p_limit,p_cursor));
$$;
create or replace function public.list_admin_orders(p_filter text default 'all',p_limit integer default 20,p_cursor jsonb default null) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare caller uuid:=private.orders_caller();
begin
  if not private.is_admin() then raise exception using errcode='PT403',message='SF_FORBIDDEN'; end if;
  return private.enrich_order_page(private.orders_page(caller,true,p_filter,p_limit,p_cursor));
end $$;

create or replace function public.get_order(p_order_id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare caller uuid:=private.orders_caller(); administrator boolean:=private.is_admin(); selected public.orders%rowtype;
begin
  select * into selected from public.orders o where o.id=p_order_id and (administrator or o.user_id=caller);
  if not found then raise exception using errcode='PT404',message='SF_ORDER_NOT_FOUND'; end if;
  return (to_jsonb(selected)-'user_id'-'checkout_quote_id') || jsonb_build_object('schema_version',1,
    'items',(select coalesce(jsonb_agg((to_jsonb(i)-'order_id')||jsonb_build_object('review_status',r.moderation_status)
      order by i.line_no),'[]'::jsonb) from public.order_items i left join public.product_reviews r
      on r.product_id=i.product_id and r.user_id=selected.user_id where i.order_id=selected.id),
    'events',(select coalesce(jsonb_agg(to_jsonb(h)-'actor_user_id'-'order_id' order by h.version),'[]'::jsonb)
      from public.order_status_history h where h.order_id=selected.id),
    'allowed_transitions',private.order_transitions(selected.status,selected.user_id=caller,administrator));
end $$;

create table private.reorder_receipts (
  user_id uuid not null references auth.users(id) on delete cascade,request_id uuid not null,
  order_id uuid not null references public.orders(id) on delete restrict,created_at timestamptz not null default clock_timestamp(),
  primary key(user_id,request_id)
);
alter table private.reorder_receipts enable row level security;
revoke all on private.reorder_receipts from public,anon,authenticated;
create function public.reorder_order(p_order_id uuid,p_request_id uuid) returns void
language plpgsql security definer set search_path='' as $$
declare caller uuid:=private.require_active_account(); previous uuid; line record;
begin
  if p_order_id is null or p_request_id is null then raise exception using errcode='PT400',message='SF_INVALID_INPUT'; end if;
  perform private.orders_lock_caller(caller);
  select order_id into previous from private.reorder_receipts where user_id=caller and request_id=p_request_id;
  if found then
    if previous<>p_order_id then raise exception using errcode='PT409',message='SF_REQUEST_CONFLICT'; end if;
    return;
  end if;
  perform 1 from public.orders where id=p_order_id and user_id=caller and status='completed' for share;
  if not found then raise exception using errcode='PT403',message='SF_REORDER_NOT_ALLOWED'; end if;
  for line in select variant_id,quantity from public.order_items where order_id=p_order_id order by variant_id loop
    perform public.mutate_cart(line.variant_id,line.quantity,'add',md5(p_request_id::text||line.variant_id::text)::uuid);
  end loop;
  insert into private.reorder_receipts(user_id,request_id,order_id) values(caller,p_request_id,p_order_id);
end $$;
revoke all on function public.list_admin_reviews(text,integer),public.moderate_product_review(uuid,text,integer,text),
  public.reorder_order(uuid,uuid) from public,anon,authenticated;
grant execute on function public.list_admin_reviews(text,integer),public.moderate_product_review(uuid,text,integer,text),
  public.reorder_order(uuid,uuid) to authenticated;
notify pgrst,'reload schema';
commit;
