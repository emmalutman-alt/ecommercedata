``sql
-- Store 2 orders (Shopify REST format, loaded from files).
-- Column list and order must match stg_shopify2__orders so the two can be unioned.

with orders as (
    select *
    from {{ source('store2data', 'shopify_order') }}
    where not {{ to_bool('_fivetran_deleted') }}
      and not {{ to_bool('test') }}
),

url_tags as (
    select
        {{ to_id('order_id') }} as order_id,
        max(case when lower(key) = 'utm_source'   then value end) as utm_source,
        max(case when lower(key) = 'utm_medium'   then value end) as utm_medium,
        max(case when lower(key) = 'utm_campaign' then value end) as utm_campaign
    from {{ source('store2data', 'shopify_order_url_tag') }}
    group by 1
),

refunds as (
    select
        {{ to_id('order_id') }} as order_id,
        sum({{ to_num('amount') }}) as refunds
    from {{ source('store2data', 'shopify_transaction') }}
    where lower(kind) = 'refund'
      and lower(status) = 'success'
    group by 1
)

select
    'store2data'                        as store_key,
    {{ to_id('o.id') }}                 as order_id,
    o.name                              as order_name,
    {{ to_id('o.customer_id') }}        as customer_id,
    {{ norm_email('o.email') }}         as email,
    {{ to_ts('o.created_at') }}         as ordered_at,
    {{ to_ts('o.processed_at') }}       as processed_at,
    {{ to_ts('o.cancelled_at') }}       as cancelled_at,
    o.currency                          as currency,
    {{ to_num('o.total_price') }}       as gross_revenue,
    {{ to_num('o.subtotal_price') }}    as subtotal,
    {{ to_num('o.total_discounts') }}   as discounts,
    {{ to_num('o.total_tax') }}         as tax,
    null::numeric                       as shipping,
    coalesce(r.refunds, 0)              as refunds,
    o.financial_status                  as financial_status,
    o.source_name                       as source_name,
    null::text                          as sales_channel,
    nullif(o.landing_site_base_url, '') as landing_site,
    nullif(o.referring_site, '')        as referring_site,
    u.utm_source,
    u.utm_medium,
    u.utm_campaign
from orders o
left join url_tags u on u.order_id = {{ to_id('o.id') }}
left join refunds r  on r.order_id = {{ to_id('o.id') }}
```
