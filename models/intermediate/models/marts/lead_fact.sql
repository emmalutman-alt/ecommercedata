```sql
-- One row per HubSpot contact: lifecycle stage, source, and whether/when they bought.

with contacts as (
    select
        {{ customer_key('email', "'hubspot'", 'contact_id') }} as customer_key,
        *
    from {{ ref('stg_hubspot2__contacts') }}
),

purchases as (
    select
        customer_key,
        count(*)                as order_count,
        sum(net_revenue)        as lifetime_net_revenue,
        min(ordered_at)         as first_order_at
    from {{ ref('order_fact') }}
    where not is_cancelled
    group by 1
)

select
    c.contact_id,
    c.customer_key,
    c.email,
    c.first_name,
    c.last_name,
    c.company,
    c.created_at,
    date_trunc('month', c.created_at)::date           as created_month,
    c.lifecycle_stage,
    c.record_source,
    c.original_source,
    {{ hubspot_channel('c.original_source') }}        as original_channel,
    c.original_source_detail_1,
    c.original_source_detail_2,
    c.latest_source,
    {{ hubspot_channel('c.latest_source') }}          as latest_channel,
    c.latest_source_at,
    c.became_lead_at,
    c.became_customer_at,
    coalesce(p.order_count, 0) > 0                    as has_purchased,
    coalesce(p.order_count, 0)                        as order_count,
    coalesce(p.lifetime_net_revenue, 0)               as lifetime_net_revenue,
    p.first_order_at,
    p.first_order_at > c.created_at                   as purchased_after_becoming_contact,
    round((extract(epoch from (p.first_order_at - c.created_at)) / 86400.0)::numeric, 1)
                                                      as days_from_contact_to_first_order
from contacts c
left join purchases p on p.customer_key = c.customer_key
```
