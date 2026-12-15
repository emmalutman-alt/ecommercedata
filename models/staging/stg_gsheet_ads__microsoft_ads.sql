{{ config(enabled=var('gsheet_ads__microsoft_ads_enabled', true)) }}

/*
  Microsoft Advertising (Bing Ads) export -> standardized ad reporting columns.

  Expected export: Microsoft Advertising > Campaigns > Ads tab, Segment > Time
  > Day, with the ID columns added (Account ID, Campaign ID, Ad group ID,
  Ad ID), downloaded and pasted into a Google Sheet.

  Format the ID columns as Plain text in Sheets before pasting so long IDs are
  not rounded.

  Package parity: the Fivetran microsoft_ads package reports clicks,
  impressions, spend, conversions and revenue (-> conversions_value).
  EDIT THE LEFT SIDE of each line below to match your table's column names.
*/

with source as (
    select * from {{ source('gsheet_microsoft_ads', 'microsoft_ads') }}
),

mapped as (
    select
        day                 as raw_date_day,
        account_id          as raw_account_id,
        account_name        as raw_account_name,
        campaign_id         as raw_campaign_id,
        campaign            as raw_campaign_name,    -- "Campaign"
        ad_group_id         as raw_ad_group_id,
        ad_group            as raw_ad_group_name,    -- "Ad group"
        ad_id               as raw_ad_id,
        ad_title            as raw_ad_name,          -- "Ad title"
        clicks              as raw_clicks,
        impr_               as raw_impressions,      -- "Impr."
        spend               as raw_spend,
        conv_               as raw_conversions,      -- "Conv."
        revenue             as raw_conversions_value,
        {{ gsheet_ads_row_order(source('gsheet_microsoft_ads', 'microsoft_ads')) }} as _row
    from source
),

{{ gsheet_ads_standardize('mapped', 'microsoft_ads') }}
