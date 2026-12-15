# Tee Xpress

Native iPhone shop for [Tee Xpress](https://www.teexpress.co.uk): custom tees, hoodies and sweatshirts. Product data comes from the public Shopify feeds (`/products.json`, `/collections.json`). Checkout opens the store’s cart permalink in an in-app browser.

On the phone the app is named **Tee Xpress**. The App Store Connect record is **Tee Xpress Custom Prints** (Apple ID 6847822728, bundle `uk.co.teexpress.shop`, SKU `teexpressshop001`, English (U.K.)).

Version **1.0.0**, build **1**.

## TestFlight

GitHub Actions workflow **iOS TestFlight** signs with the App Store Connect API key already stored on this repo and uploads to the existing app. It does not print those secrets.

The workflow registers bundle id `uk.co.teexpress.shop` if needed. If the app record is missing it stops and says to create it in the App Store Connect website. The API cannot create the app. When the record exists, the same run uploads the build, waits until it is VALID, adds it to the internal **Team** group, and invites `kapz_news_booze@hotmail.com`.
