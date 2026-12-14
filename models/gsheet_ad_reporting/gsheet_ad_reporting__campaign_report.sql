{{ config(materialized='table') }}

-- Daily performance by campaign across all platforms.
-- Mirrors ad_reporting__campaign_report.

select
    source_relation,
    date_day,
    platform,
    account_id,
    max(account_name) as account_name,
    campaign_id,
    max(campaign_name) as campaign_name,
    sum(clicks) as clicks,
    sum(impressions) as impressions,
    sum(spend) as spend,
    sum(conversions) as conversions,
    sum(conversions_value) as conversions_value
from {{ ref('int_gsheet_ads__unioned') }}
group by 1, 2, 3, 4, 6
