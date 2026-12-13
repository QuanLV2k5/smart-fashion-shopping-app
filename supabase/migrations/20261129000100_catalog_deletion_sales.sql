-- Admin catalog lifecycle and completed-order analytics. Historical orders stay intact.
begin;

alter table public.categories add column deleted_at timestamptz;
alter table public.products add column deleted_at timestamptz;
create policy categories_not_deleted on public.categories as restrictive
  for all to anon,authenticated using (deleted_at is null) with check (deleted_at is null);
create policy products_not_deleted on public.products as restrictive
  for all to anon,authenticated using (deleted_at is null) with check (deleted_at is null);

-- Synchronize product assignment with category deletion, including concurrent inserts.
create function private.require_live_category() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  perform 1 from public.categories where id=new.category_id and deleted_at is null for key share;
  if not found then raise exception using errcode='PT409',message='SF_CATEGORY_UNAVAILABLE'; end if;
  return new;
end $$;
revoke all on function private.require_live_category() from public,anon,authenticated;
create trigger products_live_category before insert or update of category_id on public.products
  for each row execute function private.require_live_category();

create function public.delete_admin_product(p_product_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
begin
  perform private.require_active_account();
  if not private.is_admin() then raise exception using errcode='PT403',message='SF_FORBIDDEN'; end if;
  if p_product_id is null then raise exception using errcode='PT400',message='SF_INVALID_INPUT'; end if;
  update public.products set deleted_at=coalesce(deleted_at,clock_timestamp()),is_visible=false
  where id=p_product_id;
  if not found then raise exception using errcode='PT404',message='SF_PRODUCT_NOT_FOUND'; end if;
  return jsonb_build_object('deleted',true);
end $$;

create function public.delete_admin_category(p_category_id uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
begin
  perform private.require_active_account();
  if not private.is_admin() then raise exception using errcode='PT403',message='SF_FORBIDDEN'; end if;
  if p_category_id is null then raise exception using errcode='PT400',message='SF_INVALID_INPUT'; end if;
  perform 1 from public.categories where id=p_category_id for update;
  if not found then raise exception using errcode='PT404',message='SF_CATEGORY_NOT_FOUND'; end if;
  if exists(select 1 from public.products where category_id=p_category_id and deleted_at is null) then
    raise exception using errcode='PT409',message='SF_CATEGORY_HAS_PRODUCTS';
  end if;
  update public.categories set deleted_at=coalesce(deleted_at,clock_timestamp()),is_active=false
  where id=p_category_id;
  return jsonb_build_object('deleted',true);
end $$;

create index orders_completed_date_idx on public.orders(completed_at)
  where status='completed';

create function public.get_admin_sales(p_days integer default 30) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare first_day date; last_day date; result jsonb;
begin
  perform private.require_active_account();
  if not private.is_admin() then raise exception using errcode='PT403',message='SF_FORBIDDEN'; end if;
  if p_days is null or p_days not in (7,30) then
    raise exception using errcode='PT400',message='SF_INVALID_INPUT'; end if;
  last_day := (now() at time zone 'Asia/Ho_Chi_Minh')::date;
  first_day := last_day-p_days+1;
  with completed as materialized (
    select id,completed_at,subtotal_vnd from public.orders
    where status='completed'
      and completed_at >= (first_day::timestamp at time zone 'Asia/Ho_Chi_Minh')
      and completed_at < ((last_day+1)::timestamp at time zone 'Asia/Ho_Chi_Minh')
  ), daily_orders as (
    select (completed_at at time zone 'Asia/Ho_Chi_Minh')::date as day,
      sum(subtotal_vnd)::bigint as revenue,count(*) as orders from completed group by 1
  ), daily_units as (
    select (o.completed_at at time zone 'Asia/Ho_Chi_Minh')::date as day,
      sum(i.quantity)::bigint as units
    from completed o join public.order_items i on i.order_id=o.id group by 1
  ), ranking as (
    select i.product_id,(array_agg(i.product_name order by o.completed_at desc,i.order_id))[1] as name,
      sum(i.quantity)::bigint as units,sum(i.line_total_vnd)::bigint as revenue
    from completed o join public.order_items i on i.order_id=o.id
    group by i.product_id order by units desc,i.product_id limit 10
  )
  select jsonb_build_object(
    'days',p_days,'start_date',first_day,'end_date',last_day,
    'revenue_vnd',coalesce((select sum(subtotal_vnd)::bigint from completed),0),
    'completed_orders',(select count(*) from completed),
    'units_sold',coalesce((select sum(i.quantity)::bigint from completed o join public.order_items i on i.order_id=o.id),0),
    'daily',(select jsonb_agg(jsonb_build_object('date',d.day::date,
        'revenue_vnd',coalesce(r.revenue,0),'orders',coalesce(r.orders,0),'units',coalesce(u.units,0)) order by d.day)
      from generate_series(first_day::timestamp,last_day::timestamp,interval '1 day') d(day)
      left join daily_orders r on r.day=d.day::date left join daily_units u on u.day=d.day::date),
    'products',coalesce((select jsonb_agg(to_jsonb(r) order by r.units desc,r.product_id) from ranking r),'[]'::jsonb)
  ) into result;
  return result;
end $$;

-- Public aggregate only: no buyer, order ID, address, revenue or payment details.
create function public.get_best_sellers() returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
  if auth.uid() is not null then perform private.require_active_account(); end if;
  return (select coalesce(jsonb_agg(to_jsonb(r) order by r.units desc,r.product_id),'[]'::jsonb)
    from (
      select i.product_id,sum(i.quantity)::bigint as units
      from public.order_items i join public.orders o on o.id=i.order_id
      join public.products p on p.id=i.product_id join public.categories c on c.id=p.category_id
      where o.status='completed' and p.is_visible and c.is_active
        and p.deleted_at is null and c.deleted_at is null
      group by i.product_id order by units desc,i.product_id limit 10
    ) r);
end $$;

revoke all on function public.delete_admin_product(uuid),public.delete_admin_category(uuid),
  public.get_admin_sales(integer),public.get_best_sellers() from public,anon,authenticated;
grant execute on function public.delete_admin_product(uuid),public.delete_admin_category(uuid),
  public.get_admin_sales(integer) to authenticated;
grant execute on function public.get_best_sellers() to anon,authenticated;
notify pgrst,'reload schema';
commit;
