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

    {#- TikTok, Amazon and Microsoft Ads only arrive through the Google Sheets uploads, so they
        come from int_gsheet_ads__unioned (ad level) rolled up to day x campaign.
        Only these platforms are taken from the sheets: Facebook and Google
        already come from the connectors above, and taking them twice would
        double-count spend. Each platform follows its gsheet_ads__<platform>_enabled var. -#}
    {%- set gsheet_platforms = [] -%}
    {%- if var('gsheet_ads__tiktok_ads_enabled', true) -%}{%- do gsheet_platforms.append('tiktok_ads') -%}{%- endif -%}
    {%- if var('gsheet_ads__amazon_ads_enabled', true) -%}{%- do gsheet_platforms.append('amazon_ads') -%}{%- endif -%}
    {%- if var('gsheet_ads__microsoft_ads_enabled', true) -%}{%- do gsheet_platforms.append('microsoft_ads') -%}{%- endif -%}

    {% if gsheet_platforms | length > 0 %}

    union all

    select
        date_day                                              as spend_date,
        case platform
            when 'tiktok_ads' then '{{ var("ad_spend__tiktok_ads_store_key", "shopify2") }}'
            when 'amazon_ads' then '{{ var("ad_spend__amazon_ads_store_key", "shopify2") }}'
            when 'microsoft_ads' then '{{ var("ad_spend__microsoft_ads_store_key", "shopify2") }}'
        end                                                   as store_key,
        case platform
            when 'tiktok_ads' then 'TikTok Ads'
            when 'amazon_ads' then 'Amazon Ads'
            when 'microsoft_ads' then 'Microsoft Ads'
        end                                                   as platform,
        case platform
            when 'tiktok_ads' then 'Paid Social'
            when 'amazon_ads' then 'Paid Other'
            when 'microsoft_ads' then 'Paid Search'
        end                                                   as channel,
        account_id,
        campaign_id,
        max(campaign_name)                                    as campaign_name,
        sum(spend)::numeric                                   as spend,
        sum(impressions)::numeric                             as impressions,
        sum(clicks)::numeric                                  as clicks,
        sum(conversions)::numeric                             as conversions,
        sum(conversions_value)::numeric                       as conversions_value
    from {{ ref('int_gsheet_ads__unioned') }}
    where platform in ('{{ gsheet_platforms | join("', '") }}')
    group by date_day, platform, account_id, campaign_id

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