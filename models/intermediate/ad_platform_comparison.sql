{#- Like-for-like platform comparison over one shared date window.
    Lifetime totals in ad_spend_fact are not comparable: platforms start on different dates
    (TikTok 2026-11-01; Microsoft and Amazon 2026-11-15). Override the window with
    --vars '{comparison_start_date: 2026-11-15, comparison_end_date: 2026-12-13}'.
    ROAS is only meaningful where conversions_value exists. Facebook is split by store_key
    because Store 1 ('shopify') has no purchase data and would dilute Store 2 ('store2data'). -#}
select
    platform,
    channel,
    store_key,
    count(distinct campaign_id)                              as campaigns,
    count(distinct spend_date)                               as days_with_spend,
    min(spend_date)                                          as first_spend_date,
    max(spend_date)                                          as last_spend_date,
    sum(spend)                                               as spend,
    sum(impressions)                                         as impressions,
    sum(clicks)                                              as clicks,
    sum(conversions)                                         as conversions,
    sum(conversions_value)                                   as conversions_value,
    sum(spend) / nullif(sum(clicks), 0)                      as cpc,
    1000 * sum(spend) / nullif(sum(impressions), 0)          as cpm,
    sum(spend) / nullif(sum(conversions), 0)                 as cost_per_conversion,
    sum(conversions_value) / nullif(sum(spend), 0)           as roas
from {{ ref('ad_spend_fact') }}
where spend_date between '{{ var("comparison_start_date", "2026-11-15") }}'::date
                     and '{{ var("comparison_end_date", "2026-12-13") }}'::date
group by platform, channel, store_key
