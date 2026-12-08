``sql
-- One row per person, unified across Shopify (both stores) and HubSpot by email.
-- Values from the customer_overrides seed win over Shopify, which wins over HubSpot.

with shopify as (
    select
        customer_key,
        max(email) as email,
        (array_agg(first_name order by customer_created_at desc nulls last)
            filter (where first_name is not null))[1]            as first_name,
        (array_agg(last_name order by customer_created_at desc nulls last)
            filter (where last_name is not null))[1]             as last_name,
        (array_agg(phone order by customer_created_at desc nulls last)
            filter (where phone is not null))[1]                 as phone,
        (array_agg(email_marketing_state order by customer_created_at desc nulls last)
            filter (where email_marketing_state is not null))[1] as email_marketing_state,
        min(customer_created_at)                                 as shopify_created_at,
        string_agg(distinct store_key, ', ' order by store_key)  as shopify_stores
    from {{ ref('int_customers__unioned') }}
    group by 1
),

hubspot as (
    select distinct on (customer_key) *
    from (
        select
            {{ customer_key('email', "'hubspot'", 'contact_id') }} as customer_key,
            *
        from {{ ref('stg_hubspot2__contacts') }}
    ) c
    order by customer_key, created_at asc nulls last
),

orders as (
    select
        customer_key,
        max(email)                                                   as email,
        count(*) filter (where not is_cancelled)                     as order_count,
        coalesce(sum(gross_revenue) filter (where not is_cancelled), 0) as lifetime_gross_revenue,
        coalesce(sum(net_revenue) filter (where not is_cancelled), 0)   as lifetime_net_revenue,
        min(ordered_at) filter (where not is_cancelled)              as first_order_at,
        max(ordered_at) filter (where not is_cancelled)              as last_order_at,
        string_agg(distinct store_key, ', ' order by store_key)      as order_stores
    from {{ ref('order_fact') }}
    group by 1
),

overrides as (
    select
        md5({{ norm_email('email') }})       as customer_key,
        nullif(first_name::text, '')         as first_name,
        nullif(last_name::text, '')          as last_name,
        nullif(customer_segment::text, '')   as customer_segment,
        nullif(region::text, '')             as region,
        {{ to_bool('is_excluded') }}         as is_excluded
    from {{ ref('customer_overrides') }}
    where {{ norm_email('email') }} is not null
),

spine as (
    select customer_key from shopify
    union
    select customer_key from hubspot
    union
    select customer_key from orders
)

select
    s.customer_key,
    coalesce(sh.email, hs.email, o.email)                    as email,
    coalesce(ov.first_name, sh.first_name, hs.first_name)    as first_name,
    coalesce(ov.last_name, sh.last_name, hs.last_name)       as last_name,
    coalesce(sh.phone, hs.phone)                             as phone,
    hs.company,
    hs.job_title,
    hs.city,
    hs.state,
    hs.country,
    ov.customer_segment,
    ov.region,
    coalesce(ov.is_excluded, false)                          as is_excluded,

    -- Shopify
    sh.shopify_stores,
    sh.shopify_created_at,
    sh.email_marketing_state,

    -- HubSpot
    hs.contact_id                                            as hubspot_contact_id,
    hs.created_at                                            as hubspot_created_at,
    hs.lifecycle_stage,
    hs.original_source                                       as hubspot_original_source,

    -- Orders
    coalesce(o.order_count, 0)                               as order_count,
    coalesce(o.lifetime_gross_revenue, 0)                    as lifetime_gross_revenue,
    coalesce(o.lifetime_net_revenue, 0)                      as lifetime_net_revenue,
    o.lifetime_net_revenue / nullif(o.order_count, 0)        as average_order_value,
    o.first_order_at,
    o.last_order_at,
    o.order_stores,

    -- Flags
    coalesce(o.order_count, 0) > 0                           as is_customer,
    sh.customer_key is not null                              as in_shopify,
    hs.customer_key is not null                              as in_hubspot,
    least(sh.shopify_created_at, hs.created_at, o.first_order_at) as first_seen_at
from spine s
left join shopify sh   on sh.customer_key = s.customer_key
left join hubspot hs   on hs.customer_key = s.customer_key
left join orders o     on o.customer_key = s.customer_key
left join overrides ov on ov.customer_key = s.customer_key
```

