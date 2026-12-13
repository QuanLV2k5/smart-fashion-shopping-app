-- Cloud verification with disposable fixtures. No customer data is retained.
begin;
insert into auth.users(id,email,raw_user_meta_data) values
 ('94003000-0000-4000-8000-000000000001','commerce-customer@example.com','{"full_name":"Commerce QA Customer"}'),
 ('94003000-0000-4000-8000-000000000003','commerce-admin@example.com','{"full_name":"Commerce QA Admin"}');
update public.user_roles set role='admin' where user_id='94003000-0000-4000-8000-000000000003';
select set_config('qa.base_revenue',coalesce((select sum(subtotal_vnd) from public.orders
  where status='completed' and completed_at >= (((now() at time zone 'Asia/Ho_Chi_Minh')::date-6)::timestamp at time zone 'Asia/Ho_Chi_Minh')),0)::text,true);
select set_config('qa.base_units',coalesce((select sum(i.quantity) from public.orders o join public.order_items i on i.order_id=o.id
  where o.status='completed' and o.completed_at >= (((now() at time zone 'Asia/Ho_Chi_Minh')::date-6)::timestamp at time zone 'Asia/Ho_Chi_Minh')),0)::text,true);
insert into public.categories(id,name,slug) values('f1290000-0000-0000-0000-000000000001','QA Sales Rollback','qa-sales-rollback');
insert into public.products(id,category_id,code,name,price_vnd) values
 ('f1290000-0000-0000-0000-000000000011','f1290000-0000-0000-0000-000000000001','QA29-A','QA Alpha',9000),
 ('f1290000-0000-0000-0000-000000000012','f1290000-0000-0000-0000-000000000001','QA29-B','QA Beta',9000);
insert into public.product_variants(id,product_id,sku,size,color,stock) values
 ('f1290000-0000-0000-0000-000000000021','f1290000-0000-0000-0000-000000000011','QA29-A-M','M','Black',10),
 ('f1290000-0000-0000-0000-000000000022','f1290000-0000-0000-0000-000000000011','QA29-A-L','L','Black',10),
 ('f1290000-0000-0000-0000-000000000023','f1290000-0000-0000-0000-000000000012','QA29-B-M','M','White',10);
insert into public.orders(id,order_number,user_id,checkout_quote_id,source_address_id,delivery_address,
  status,subtotal_vnd,shipping_vnd,total_vnd,shipping_rule_version,created_at,updated_at,completed_at,cancelled_at,stock_restored_at)
select id,code,'94003000-0000-4000-8000-000000000001',gen_random_uuid(),gen_random_uuid(),'{}'::jsonb,
  status,subtotal,25000,subtotal+25000,'qa',now(),now(),
  case when status='completed' then now() end,case when status='cancelled' then now() end,
  case when status='cancelled' then now() end
from (values
 ('f1290000-0000-0000-0000-000000000031'::uuid,'QA29-1','completed',10000),
 ('f1290000-0000-0000-0000-000000000032'::uuid,'QA29-2','completed',4000),
 ('f1290000-0000-0000-0000-000000000033'::uuid,'QA29-3','cancelled',198000),
 ('f1290000-0000-0000-0000-000000000034'::uuid,'QA29-4','pending',198000)
) v(id,code,status,subtotal);
insert into public.order_items(order_id,variant_id,product_id,line_no,product_code,product_name,sku,size,color,image_paths,quantity,unit_price_vnd,created_at)
select order_id::uuid,variant_id::uuid,product_id::uuid,line_no,'QA29','QA Historical','QA','M','Black','{}',quantity,price,now()
from (values
 ('f1290000-0000-0000-0000-000000000031','f1290000-0000-0000-0000-000000000021','f1290000-0000-0000-0000-000000000011',1,2,2000),
 ('f1290000-0000-0000-0000-000000000031','f1290000-0000-0000-0000-000000000022','f1290000-0000-0000-0000-000000000011',2,3,2000),
 ('f1290000-0000-0000-0000-000000000032','f1290000-0000-0000-0000-000000000023','f1290000-0000-0000-0000-000000000012',1,4,1000),
 ('f1290000-0000-0000-0000-000000000033','f1290000-0000-0000-0000-000000000021','f1290000-0000-0000-0000-000000000011',1,99,2000),
 ('f1290000-0000-0000-0000-000000000034','f1290000-0000-0000-0000-000000000021','f1290000-0000-0000-0000-000000000011',1,99,2000)
) v(order_id,variant_id,product_id,line_no,quantity,price);

select set_config('request.jwt.claims','{"sub":"94003000-0000-4000-8000-000000000003","role":"authenticated"}',true);
set local role authenticated;
do $$ declare report jsonb; ranking jsonb; begin
  report:=public.get_admin_sales(7);
  if (report->>'revenue_vnd')::bigint <> current_setting('qa.base_revenue')::bigint+14000 then
    raise exception 'Revenue includes wrong statuses, shipping or current prices'; end if;
  if (report->>'units_sold')::bigint <> current_setting('qa.base_units')::bigint+9 then
    raise exception 'Units double counted or includes noncompleted orders'; end if;
  if jsonb_array_length(report->'daily')<>7 then raise exception 'Daily zero fill missing'; end if;
  if (select sum((d->>'revenue_vnd')::bigint) from jsonb_array_elements(report->'daily') d)<>(report->>'revenue_vnd')::bigint then
    raise exception 'Chart and summary mismatch'; end if;
  ranking:=public.get_best_sellers();
  if not exists(select 1 from jsonb_array_elements(ranking) r where r->>'product_id'='f1290000-0000-0000-0000-000000000011' and (r->>'units')::int=5) then
    raise exception 'Ranking does not sum variants correctly'; end if;
  begin perform public.delete_admin_category('f1290000-0000-0000-0000-000000000001');
    raise exception 'Nonempty category deleted'; exception when sqlstate 'PT409' then null; end;
  perform public.delete_admin_product('f1290000-0000-0000-0000-000000000011');
  perform public.delete_admin_product('f1290000-0000-0000-0000-000000000011');
  if exists(select 1 from public.products where id='f1290000-0000-0000-0000-000000000011') then
    raise exception 'Deleted product remains in admin list'; end if;
  if exists(select 1 from jsonb_array_elements(public.get_best_sellers()) r where r->>'product_id'='f1290000-0000-0000-0000-000000000011') then
    raise exception 'Deleted product remains in storefront ranking'; end if;
  if (public.get_admin_sales(7)->>'revenue_vnd')::bigint <> current_setting('qa.base_revenue')::bigint+14000 then
    raise exception 'Deletion changed historical revenue'; end if;
  perform public.delete_admin_product('f1290000-0000-0000-0000-000000000012');
  perform public.delete_admin_category('f1290000-0000-0000-0000-000000000001');
  begin insert into public.products(code,category_id,name,price_vnd) values('QA29-INVALID','f1290000-0000-0000-0000-000000000001','Invalid',1000);
    raise exception 'Assigned product to deleted category'; exception when sqlstate 'PT409' then null; end;
end $$;
reset role;
select set_config('request.jwt.claims','{"sub":"94003000-0000-4000-8000-000000000001","role":"authenticated"}',true);
set local role authenticated;
do $$ begin
  begin perform public.get_admin_sales(7); raise exception 'Customer can read sales'; exception when sqlstate 'PT403' then null; end;
  begin perform public.delete_admin_product('f1290000-0000-0000-0000-000000000011'); raise exception 'Customer can delete'; exception when sqlstate 'PT403' then null; end;
end $$;
reset role;
select set_config('request.jwt.claims','{"role":"anon"}',true);
set local role anon;
do $$ declare ranking jsonb; begin
  ranking:=public.get_best_sellers();
  if jsonb_array_length(ranking)>10 then raise exception 'Public top 10 limit'; end if;
  if exists(select 1 from jsonb_array_elements(ranking) r where r ? 'revenue' or r ? 'user_id' or r ? 'order_id') then
    raise exception 'Private fields leaked'; end if;
  if has_function_privilege(current_user,'public.get_admin_sales(integer)','execute') then
    raise exception 'Anon can execute admin report'; end if;
end $$;
reset role;
select 'PASS' as catalog_deletion_sales_rls;
rollback;
