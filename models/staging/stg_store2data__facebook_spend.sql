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
)

-- Purchase conversions and their value live in separate action tables (one row per ad x day x
-- action_type), so pre-aggregate them to ad x day before joining to avoid fanning out spend.
purchases as (
    select
        {{ to_id('ad_id') }}       as ad_id,
        {{ to_date('date') }}      as spend_date,
        sum({{ to_num('value') }}) as conversions
    from {{ source('store2data', 'facebook_ads_basic_ad_actions') }}
    where action_type = 'offsite_conversion.fb_pixel_purchase'
    group by 1, 2
),

purchase_values as (
    select
        {{ to_id('ad_id') }}       as ad_id,
        {{ to_date('date') }}      as spend_date,
        sum({{ to_num('value') }}) as conversions_value
    from {{ source('store2data', 'facebook_ads_basic_ad_action_values') }}
    where action_type = 'offsite_conversion.fb_pixel_purchase'
    group by 1, 2
)

select
    {{ to_date('b.date') }}                        as spend_date,
    'store2data'                                   as store_key,
    'Facebook Ads'                                 as platform,
    'Paid Social'                                  as channel,
    {{ to_id('b.account_id') }}                    as account_id,
    a.campaign_id,
    c.campaign_name,
    sum({{ to_num('b.spend') }})                   as spend,
    sum({{ to_num('b.impressions') }})             as impressions,
    sum({{ to_num('b.inline_link_clicks') }})      as clicks,
    sum(p.conversions)                             as conversions,
    sum(pv.conversions_value)                      as conversions_value
from {{ source('store2data', 'facebook_ads_basic_ad') }} b
left join ads a       on a.ad_id = {{ to_id('b.ad_id') }} and a.rn = 1
left join campaigns c on c.campaign_id = a.campaign_id and c.rn = 1
left join purchases p        on p.ad_id = {{ to_id('b.ad_id') }} and p.spend_date = {{ to_date('b.date') }}
left join purchase_values pv on pv.ad_id = {{ to_id('b.ad_id') }} and pv.spend_date = {{ to_date('b.date') }}
group by 1, 2, 3, 4, 5, 6, 7