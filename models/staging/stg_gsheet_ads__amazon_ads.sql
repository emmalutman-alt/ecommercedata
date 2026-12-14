{{ config(enabled=var('gsheet_ads__amazon_ads_enabled', true)) }}

/*
  Amazon Ads console export -> standardized ad reporting columns.

  Expected export: Amazon Ads console > Measurement & Reporting > Sponsored
  Products "Advertised product" report, time unit Daily, pasted into a Sheet.

  Console exports usually have names but no campaign/ad group IDs, and no
  advertiser/profile at all. So:
    - account comes from vars in dbt_project.yml
    - campaign/ad group IDs fall back to their names (handled in the macro)
    - the advertised ASIN is used as the "ad", like the Fivetran amazon_ads
      package does with advertised products

  Attribution window: console exports default to 7-day sales/orders for
  Sponsored Products. Whatever window you choose, use the same one every upload.
  EDIT THE LEFT SIDE of each line below to match your table's column names.
*/

with source as (
    select * from {{ source('gsheet_amazon_ads', 'amazon_ads') }}
),

mapped as (
    select
        date                                                   as raw_date_day,
        '{{ var("gsheet_ads__amazon_ads_account_id") }}'       as raw_account_id,
        '{{ var("gsheet_ads__amazon_ads_account_name") }}'     as raw_account_name,
        null                                                   as raw_campaign_id,
        campaign_name                                          as raw_campaign_name,
        null                                                   as raw_ad_group_id,
        ad_group_name                                          as raw_ad_group_name,
        advertised_asin                                        as raw_ad_id,
        advertised_sku                                         as raw_ad_name,
        clicks                                                 as raw_clicks,
        impressions                                            as raw_impressions,
        spend                                                  as raw_spend,
        _7_day_total_orders                                    as raw_conversions,       -- "7 Day Total Orders (#)"
        _7_day_total_sales                                     as raw_conversions_value, -- "7 Day Total Sales"
        {{ gsheet_ads_row_order(source('gsheet_amazon_ads', 'amazon_ads')) }} as _row
    from source
),

{{ gsheet_ads_standardize('mapped', 'amazon_ads') }}
