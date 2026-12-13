-- Cloud verification with disposable fixtures. No customer data is retained.
begin;
insert into auth.users(id,email,raw_user_meta_data) values
 ('94003000-0000-4000-8000-000000000002','commerce-other@example.com','{"full_name":"Commerce QA Other"}'),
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
 ('f1290000-0000-0000-0000-000000000034'::uuid,'QA29-4','shipping',198000)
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


select set_config('request.jwt.claims','{"sub":"94003000-0000-4000-8000-000000000001","role":"authenticated"}',true);
set local role authenticated;
do $$ declare page jsonb; begin
  page:=public.get_product_reviews('f1290000-0000-0000-0000-000000000011');
  if not (page->>'can_review')::boolean then raise exception 'Delivered purchase not eligible'; end if;
  perform public.submit_product_review('f1290000-0000-0000-0000-000000000011',5,'QA verified review');
  perform public.submit_product_review('f1290000-0000-0000-0000-000000000011',5,'QA verified review');
  begin perform public.submit_product_review('f1290000-0000-0000-0000-000000000011',1,'Changed');
    raise exception 'Review was editable'; exception when sqlstate 'PT409' then null; end;
  page:=public.get_product_reviews('f1290000-0000-0000-0000-000000000011');
  if (page->>'can_review')::boolean or (page->>'count')::int<>0 or page->'my_review'->>'moderation_status'<>'pending' then
    raise exception 'Pending review exposed or resubmission allowed'; end if;
  perform set_config('qa.review_id',page->'my_review'->>'id',true);
  if not exists(select 1 from jsonb_array_elements(public.list_my_orders('shipping')->'items') i
      where i->>'id'='f1290000-0000-0000-0000-000000000034') then raise exception 'Shipping filter missing'; end if;
  if exists(select 1 from jsonb_array_elements(public.list_my_orders('processing')->'items') i
      where i->>'status'='shipping') then raise exception 'Processing overlaps shipping'; end if;
  if not exists(select 1 from jsonb_array_elements(public.get_order('f1290000-0000-0000-0000-000000000031')->'items') i
      where i->>'review_status'='pending') then raise exception 'Order review status missing'; end if;
  perform public.reorder_order('f1290000-0000-0000-0000-000000000031','f1300000-0000-0000-0000-000000000001');
  perform public.reorder_order('f1290000-0000-0000-0000-000000000031','f1300000-0000-0000-0000-000000000001');
  begin perform public.reorder_order('f1290000-0000-0000-0000-000000000034','f1300000-0000-0000-0000-000000000003');
    raise exception 'Nondelivered reorder allowed'; exception when sqlstate 'PT403' then null; end;
  begin perform public.list_admin_reviews(); raise exception 'Customer can moderate'; exception when sqlstate 'PT403' then null; end;
end $$;
reset role;
do $$ begin
  if (select sum(quantity) from public.cart_items where user_id='94003000-0000-4000-8000-000000000001'
      and variant_id in ('f1290000-0000-0000-0000-000000000021','f1290000-0000-0000-0000-000000000022'))<>5 then
    raise exception 'Reorder retry duplicated cart quantities'; end if;
end $$;
update public.product_variants set stock=0 where id='f1290000-0000-0000-0000-000000000022';
set local role authenticated;
do $$ begin
  begin perform public.reorder_order('f1290000-0000-0000-0000-000000000031','f1300000-0000-0000-0000-000000000002');
    raise exception 'Out of stock reorder succeeded'; exception when raise_exception then
      if sqlerrm <> 'SF_STOCK_CHANGED' then raise; end if; end;
end $$;
reset role;
do $$ begin
  if (select sum(quantity) from public.cart_items where user_id='94003000-0000-4000-8000-000000000001'
      and variant_id in ('f1290000-0000-0000-0000-000000000021','f1290000-0000-0000-0000-000000000022'))<>5 then
    raise exception 'Failed reorder partially changed cart'; end if;
end $$;
select set_config('request.jwt.claims','{"sub":"94003000-0000-4000-8000-000000000002","role":"authenticated"}',true);
set local role authenticated;
do $$ begin
  begin perform public.submit_product_review('f1290000-0000-0000-0000-000000000011',4,'Not purchased');
    raise exception 'Nonbuyer submitted review'; exception when sqlstate 'PT403' then null; end;
  begin perform public.reorder_order('f1290000-0000-0000-0000-000000000031','f1300000-0000-0000-0000-000000000004');
    raise exception 'Other user reordered private order'; exception when sqlstate 'PT403' then null; end;
end $$;
reset role;
select set_config('request.jwt.claims','{"role":"anon"}',true);
set local role anon;
do $$ begin
  if (public.get_product_reviews('f1290000-0000-0000-0000-000000000011')->>'count')::int<>0 then
    raise exception 'Pending review visible to guest'; end if;
  if has_table_privilege(current_user,'public.product_reviews','UPDATE') or
     has_function_privilege(current_user,'public.moderate_product_review(uuid,text,integer,text)','execute') then
    raise exception 'Anon can change moderation'; end if;
end $$;
reset role;
select set_config('request.jwt.claims','{"sub":"94003000-0000-4000-8000-000000000003","role":"authenticated"}',true);
set local role authenticated;
do $$ begin
  if not exists(select 1 from jsonb_array_elements(public.list_admin_reviews()->'items') i
      where i->>'id'=current_setting('qa.review_id')) then raise exception 'Review queue missing'; end if;
  perform public.moderate_product_review(current_setting('qa.review_id')::uuid,'approved',0,'');
  if (public.get_product_reviews('f1290000-0000-0000-0000-000000000011')->>'count')::int<>1 then
    raise exception 'Approved review not published'; end if;
  begin perform public.moderate_product_review(current_setting('qa.review_id')::uuid,'rejected',0,'Old');
    raise exception 'Stale moderation overwrote result'; exception when sqlstate 'PT409' then null; end;
  perform public.moderate_product_review(current_setting('qa.review_id')::uuid,'rejected',1,'QA reason');
  if (public.get_product_reviews('f1290000-0000-0000-0000-000000000011')->>'count')::int<>0 then
    raise exception 'Rejected review still visible'; end if;
end $$;
reset role;
select set_config('request.jwt.claims','{"sub":"94003000-0000-4000-8000-000000000001","role":"authenticated"}',true);
set local role authenticated;
do $$ declare own jsonb; begin
  own:=public.get_product_reviews('f1290000-0000-0000-0000-000000000011')->'my_review';
  if own->>'moderation_status'<>'rejected' or own->>'moderation_note'<>'QA reason' then
    raise exception 'Buyer cannot see own moderation feedback'; end if;
end $$;
reset role;
select 'PASS' as delivered_review_moderation_reorder;
rollback;
