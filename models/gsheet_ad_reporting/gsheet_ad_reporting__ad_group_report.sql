{{ config(materialized='table') }}

-- Daily performance by ad group (Meta: ad set) across all platforms.
-- Mirrors ad_reporting__ad_group_report. Rows from campaign-level uploads
-- (no ad group) are left out.

select
    source_relation,
    date_day,
    platform,
    account_id,
    max(account_name) as account_name,
    campaign_id,
    max(campaign_name) as campaign_name,
    ad_group_id,
    max(ad_group_name) as ad_group_name,
    sum(clicks) as clicks,
    sum(impressions) as impressions,
    sum(spend) as spend,
    sum(conversions) as conversions,
    sum(conversions_value) as conversions_value
from {{ ref('int_gsheet_ads__unioned') }}
where ad_group_id is not null
group by 1, 2, 3, 4, 6, 8
