with ads as (
    select
        {{ to_id('id') }}          as ad_id,
        {{ to_id('campaign_id') }} as campaign_id,
        row_number() over (partition by {{ to_id('id') }} order by {{ to_ts('updated_time') }} desc nulls last) as rn
    from {{ source('store2data', 'facebook_ads_ad_history') }}
),

campaigns as (
    select
        {{ to_id('id') }} as campaign_id,
        name              as campaign_name,
        row_number() over (partition by {{ to_id('id') }} order by {{ to_ts('updated_time') }} desc nulls last) as rn
    from {{ source('store2data', 'facebook_ads_campaign_history') }}
),

-- one row per ad per day, so joining purchases below cannot multiply spend
daily as (
    select
        {{ to_date('b.date') }}                    as spend_date,
        {{ to_id('b.account_id') }}                as account_id,
        {{ to_id('b.ad_id') }}                     as ad_id,
        sum({{ to_num('b.spend') }})               as spend,
        sum({{ to_num('b.impressions') }})         as impressions,
        sum({{ to_num('b.inline_link_clicks') }})  as clicks
    from {{ source('store2data', 'facebook_ads_basic_ad') }} b
    group by 1, 2, 3
),

purchases as (
    {{ facebook_ads_purchases(source('store2data', 'facebook_ads_basic_ad_actions'), 'conversions') }}
),

purchase_values as (
    {{ facebook_ads_purchases(source('store2data', 'facebook_ads_basic_ad_action_values'), 'conversions_value') }}
)

select
    d.spend_date,
    'store2data'                                   as store_key,
    'Facebook Ads'                                 as platform,
    'Paid Social'                                  as channel,
    d.account_id,
    a.campaign_id,
    c.campaign_name,
    sum(d.spend)                       as spend,
    sum(d.impressions)                 as impressions,
    sum(d.clicks)                      as clicks,
    sum(p.conversions)::numeric        as conversions,
    sum(v.conversions_value)::numeric  as conversions_value
from daily d
left join ads a              on a.ad_id = d.ad_id and a.rn = 1
left join campaigns c        on c.campaign_id = a.campaign_id and c.rn = 1
left join purchases p        on p.ad_id = d.ad_id and p.date_day = d.spend_date
left join purchase_values v  on v.ad_id = d.ad_id and v.date_day = d.spend_date
group by 1, 2, 3, 4, 5, 6, 7