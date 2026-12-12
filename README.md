# Plate Notes

Plate Notes is a Flutter web app for finding dishes, saving restaurants, and keeping a meal journal. The starter catalog focuses on verified Davao City menus and includes branches in the seven other areas listed below. Davao City is the default in Cravings and Add a Place. Both people open the same link and start with the same catalog. Each person’s selected area, saved places, visits, dish tags, and photos stay in their own browser or installed Home Screen app. The photo picker accepts JPEG, PNG, WebP, and GIF images up to 12 MB.

## Run and test

Use Flutter **3.47.7** and Python **3.10+**.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
python tool/build_web.py
python tool/serve_web.py
```

Open [the release preview](http://localhost:8080/Plate-Notes/). The deployable files are in `build/web`. The build script bundles CanvasKit and generates a versioned service worker from the release’s assets. Keep the first visit online until offline setup finishes. In desktop browser developer tools, the Application panel shows whether the page is controlled by the service worker. Once it is, go offline and reload to test local search and the journal.

Cravings searches bundled menus, dish tags, and journal dishes in the selected area. It accepts common spellings such as `pansit` and `bbq` and shows close matches for a single typo when there are no direct matches. From an empty search, **Add a Place** opens the form with the dish tag filled in so you can find it again later.

To preview the root path or a different repository name, pass `--base-href=/` or `--base-href=/your-repo/` to `tool/build_web.py`. The preview server reads that path from the built index.

## Areas and sample searches

Choose an area and type a dish or tap a craving suggestion. **Search Google Maps** uses the full location below and remains available when the local search has zero matches.

| Area | Example Google Maps query |
| --- | --- |
| Davao City | `sisig in Davao City, Philippines` |
| Tagum City | `lechon in Tagum City, Davao del Norte` |
| Maco | `barbecue in Maco, Davao de Oro` |
| Panabo City | `chicken inasal in Panabo City, Davao del Norte` |
| Carmen | `beef pares in Carmen, Davao del Norte` |
| Digos City | `halo-halo in Digos City, Davao del Sur` |
| Mabini | `seafood in Mabini, Davao de Oro` |
| Pantukan | `grilled fish in Pantukan, Davao de Oro` |

## Publish to GitHub Pages

1. In the [Plate Notes repository](https://github.com/joreenn/Plate-Notes), open **Settings → Pages** and select **GitHub Actions** under **Build and deployment → Source**.
2. Push to `main` with `git push origin main`, or open **Actions → Deploy Plate Notes to GitHub Pages → Run workflow** on `main`. The workflow detects the Pages base path, builds `build/web`, and deploys the artifact.
3. After deployment succeeds, open [Plate Notes on GitHub Pages](https://joreenn.github.io/Plate-Notes/). Use **Enforce HTTPS** in the Pages settings when the option is available. [GitHub Pages publishing guide](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

Keep using the same HTTPS URL for updates. Once the new release finishes caching, tap **Update** when Plate Notes shows the update prompt. If an older screen is stuck, open [Update Plate Notes](https://joreenn.github.io/Plate-Notes/refresh.html) online in the same browser profile. Updates replace the app cache and keep personal data in IndexedDB. Clearing website data or using a different browser profile can leave you with an empty journal.

## Install on both phones

- **Android** — Open the HTTPS URL in Chrome, open its menu, and choose **Install app** or **Add to Home screen**.
- **iPhone** — Open the HTTPS URL in Safari, tap **Share**, and choose **Add to Home Screen**. Turn on **Open as Web App** if Safari shows it, then tap **Add**.

Each person should launch Plate Notes from their own Home Screen icon before saving places or logging meals. The installed app can use a separate storage container from a browser tab, especially on iPhone.

## Update the catalog

Edit [assets/data/restaurants.json](assets/data/restaurants.json). Use one immutable `id` per branch. Keep the ID when a menu or an address changes. Each entry has the restaurant and branch names, a supported city or municipality, optional neighborhood and address, an HTTPS `menuSource`, a `checkedOn` date in ISO format, and dishes with searchable `tags`. Use `locationSource` when the branch address comes from a separate source.

Use `minPhp` for a confirmed price, `maxPhp` when a verified range has an upper bound, and `fromPhp: true` for a menu that only gives a starting price. Prices are menu snapshots, including delivery prices where the source is a delivery menu. Leave the price fields out when a price can’t be verified. The budget filter uses the lowest listed price. Set `sample: true` on any fictional fixture so the app labels it and opens a general dish-and-area Maps search.

Rebuild and deploy after editing the catalog. The app combines personal places with the bundled catalog and keeps a branch’s name and location for existing bookmarks or visits if a branch is later removed. The cover photo is illustrative. The typeface licenses are in [assets/fonts](assets/fonts).
