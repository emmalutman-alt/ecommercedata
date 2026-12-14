{{ config(enabled=var('gsheet_ads__google_ads_enabled', true)) }}

/*
  Google Ads export -> standardized ad reporting columns.

  Expected export: Google Ads > Campaigns > Ads (or a custom report) at ad level,
  segmented by Day, downloaded and pasted into a Google Sheet.

  Fivetran's Google Sheets connector turns headers into snake_case
  ("Ad group ID" -> ad_group_id, "Conv. value" -> conv_value). Check your
  table's actual column names and EDIT THE LEFT SIDE of each line below.
  Use null for anything your export doesn't have.

  Package parity: same metrics the Fivetran google_ads package rolls up
  (clicks, impressions, cost -> spend, conversions, conversions_value).
*/

with source as (
    select * from {{ source('gsheet_google_ads', 'google_ads') }}
),

mapped as (
    select
        day                 as raw_date_day,
        customer_id         as raw_account_id,       -- "Customer ID"
        account_name        as raw_account_name,     -- "Account name"
        campaign_id         as raw_campaign_id,
        campaign            as raw_campaign_name,    -- "Campaign"
        ad_group_id         as raw_ad_group_id,
        ad_group            as raw_ad_group_name,    -- "Ad group"
        ad_id               as raw_ad_id,
        null                as raw_ad_name,          -- Google Ads has no ad name
        clicks              as raw_clicks,
        impr                as raw_impressions,      -- "Impr."
        cost                as raw_spend,            -- "Cost"
        conversions         as raw_conversions,
        conv_value          as raw_conversions_value, -- "Conv. value"
        {{ gsheet_ads_row_order(source('gsheet_google_ads', 'google_ads')) }} as _row
    from source
),

{{ gsheet_ads_standardize('mapped', 'google_ads') }}
