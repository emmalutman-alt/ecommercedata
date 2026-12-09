with stats as (

    -- one row per campaign per day (the raw file splits each day by device and network)
    select
        customer_id,
        id                              as campaign_id,
        date                            as spend_date,
        sum(cost_micros) / 1000000.0    as spend,
        sum(impressions)                as impressions,
        sum(clicks)                     as clicks,
        sum(conversions)                as conversions,
        sum(conversions_value)          as conversions_value
    from {{ ref('google_ads__campaign_stats') }}
    group by 1, 2, 3

),

campaigns as (

    -- current version of each campaign only (the history file has several rows per campaign)
    select
        id   as campaign_id,
        name as campaign_name
    from {{ ref('google_ads__campaign_history') }}
    where _fivetran_active

)

select
    s.spend_date::date              as spend_date,
    'store1data'                    as store_key,
    'google_ads'                    as platform,
    'paid_search'                   as channel,
    s.customer_id::text             as account_id,
    s.campaign_id::text             as campaign_id,
    c.campaign_name,
    s.spend::numeric                as spend,
    s.impressions::bigint           as impressions,
    s.clicks::bigint                as clicks,
    s.conversions::numeric          as conversions,
    s.conversions_value::numeric    as conversions_value
from stats s
left join campaigns c using (campaign_id)