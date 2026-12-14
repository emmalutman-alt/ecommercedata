{{ config(enabled=var('gsheet_ads__tiktok_ads_enabled', true)) }}

/*
  TikTok Ads Manager export -> standardized ad reporting columns.

  Expected export: Ads Manager > Reporting > custom report at Ad level with
  Day as a dimension, including the ID columns, pasted into a Google Sheet.
  Format ID columns as Plain text in Sheets (TikTok IDs are ~19 digits).

  Package parity: the Fivetran tiktok_ads package uses clicks, impressions,
  spend, conversion and total purchase value. EDIT THE LEFT SIDE of each line
  below to match your table's column names.
*/

with source as (
    select * from {{ source('gsheet_tiktok_ads', 'tiktok_ads') }}
),

mapped as (
    select
        date                        as raw_date_day,       -- "By Day" / "Date"
        advertiser_id               as raw_account_id,     -- advertiser = account
        advertiser_name             as raw_account_name,
        campaign_id                 as raw_campaign_id,
        campaign_name               as raw_campaign_name,
        ad_group_id                 as raw_ad_group_id,
        ad_group_name               as raw_ad_group_name,
        ad_id                       as raw_ad_id,
        ad_name                     as raw_ad_name,
        clicks_destination          as raw_clicks,         -- "Clicks (destination)"
        impressions                 as raw_impressions,
        cost                        as raw_spend,
        conversions                 as raw_conversions,
        total_purchase_value        as raw_conversions_value,
        {{ gsheet_ads_row_order(source('gsheet_tiktok_ads', 'tiktok_ads')) }} as _row
    from source
),

{{ gsheet_ads_standardize('mapped', 'tiktok_ads') }}
