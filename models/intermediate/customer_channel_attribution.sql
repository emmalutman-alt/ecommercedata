``sql
-- One row per customer: first-touch, last-touch and assisted channels leading
-- up to their first purchase (or all touches so far, if they haven't bought).
--
-- Touches come from:
--   * HubSpot original source (when the contact was first seen)
--   * HubSpot latest source
--   * Shopify orders that carry UTMs / referrer / landing page (Store 2 only;
--     the Store 1 GraphQL connector doesn't expose these fields)

with first_orders as (
    select customer_key, min(ordered_at) as first_order_at
    from {{ ref('order_fact') }}
    where not is_cancelled
    group by 1
),

contacts as (
    select
        {{ customer_key('email', "'hubspot'", 'contact_id') }} as customer_key,
        *
    from {{ ref('stg_hubspot2__contacts') }}
),

touches as (
    select
        customer_key,
        coalesce(first_seen_at, created_at)         as touch_at,
        {{ hubspot_channel('original_source') }}    as channel,
        'hubspot_original_source'                   as touch_source,
        original_source_detail_1                    as touch_detail
    from contacts

    union all

    select
        customer_key,
        latest_source_at,
        {{ hubspot_channel('latest_source') }},
        'hubspot_latest_source',
        latest_source_detail_1
    from contacts

    union all

    select
        customer_key,
        ordered_at,
        {{ classify_channel('utm_source', 'utm_medium', 'referring_site', 'landing_site') }},
        'shopify_order',
        coalesce(utm_campaign, utm_source, referring_site)
    from {{ ref('order_fact') }}
    where not is_cancelled
      and coalesce(utm_source, referring_site, landing_site) is not null
),

eligible as (
    select t.*
    from touches t
    left join first_orders f on f.customer_key = t.customer_key
    where t.channel is not null
      and t.touch_at is not null
      and (f.first_order_at is null or t.touch_at <= f.first_order_at)
),

ranked as (
    select
        *,
        row_number() over (partition by customer_key order by touch_at, touch_source) as rn,
        count(*) over (partition by customer_key)                                   as n_touches
    from eligible
),

flagged as (
    select
        *,
        rn = 1         as is_first,
        rn = n_touches as is_last
    from ranked
),

summary as (
    select
        customer_key,
        max(channel)      filter (where is_first) as first_touch_channel,
        max(touch_source) filter (where is_first) as first_touch_source,
        max(touch_detail) filter (where is_first) as first_touch_detail,
        max(touch_at)     filter (where is_first) as first_touch_at,
        max(channel)      filter (where is_last)  as last_touch_channel,
        max(touch_source) filter (where is_last)  as last_touch_source,
        max(touch_detail) filter (where is_last)  as last_touch_detail,
        max(touch_at)     filter (where is_last)  as last_touch_at,
        string_agg(distinct channel, ', ' order by channel)
            filter (where not is_first and not is_last) as assisted_channels,
        count(*)                                        as touch_count,
        count(distinct channel)                         as distinct_channel_count
    from flagged
    group by 1
)

select
    c.customer_key,
    c.email,
    c.is_customer,
    c.first_order_at,
    coalesce(s.first_touch_channel, 'Unattributed') as first_touch_channel,
    s.first_touch_source,
    s.first_touch_detail,
    s.first_touch_at,
    coalesce(s.last_touch_channel, 'Unattributed')  as last_touch_channel,
    s.last_touch_source,
    s.last_touch_detail,
    s.last_touch_at,
    s.assisted_channels,
    coalesce(s.touch_count, 0)                      as touch_count,
    coalesce(s.distinct_channel_count, 0)           as distinct_channel_count
from {{ ref('customer_dim') }} c
left join summary s on s.customer_key = c.customer_key
```
