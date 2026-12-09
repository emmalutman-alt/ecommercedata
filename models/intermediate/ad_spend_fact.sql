with spend as (

    select
        spend_date, store_key, platform, channel, account_id, campaign_id, campaign_name,
        spend, impressions, clicks, conversions, conversions_value
    from {{ ref('stg_facebook_ads__spend') }}

    union all

    select
        spend_date, store_key, platform, channel, account_id, campaign_id, campaign_name,
        spend, impressions, clicks, conversions, conversions_value
    from {{ ref('stg_google_ads__spend') }}

    {% if var('include_store2data', true) %}

    union all

    select
        spend_date, store_key, platform, channel, account_id, campaign_id, campaign_name,
        spend, impressions, clicks, conversions, conversions_value
    from {{ ref('stg_store2data__facebook_spend') }}

    union all

    select
        spend_date, store_key, platform, channel, account_id, campaign_id, campaign_name,
        spend, impressions, clicks, conversions, conversions_value
    from {{ ref('stg_store2data__google_spend') }}

    {% endif %}
)

select
    md5(concat_ws(':', spend_date, store_key, platform, account_id, campaign_id)) as spend_key,
    spend_date,
    date_trunc('month', spend_date)::date                 as spend_month,
    store_key,
    platform,
    channel,
    account_id,
    campaign_id,
    campaign_name,
    coalesce(spend, 0)                                    as spend,
    coalesce(impressions, 0)                              as impressions,
    coalesce(clicks, 0)                                   as clicks,
    conversions,
    conversions_value,
    coalesce(spend, 0) / nullif(clicks, 0)                as cpc,
    1000 * coalesce(spend, 0) / nullif(impressions, 0)    as cpm
from spend
where spend_date is not null