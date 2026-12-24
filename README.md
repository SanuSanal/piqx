<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="branding/kit/svg/piqx-wordmark-on-dark.svg">
  <img src="branding/kit/svg/piqx-wordmark-on-light.svg" alt="PiqX" width="260">
</picture>

# Every big match. Live in your pocket.

Live football and cricket on Android: streams, scores and today's fixtures.<br>
No sign-up. No paywall.

[![Latest release](https://img.shields.io/github/v/release/SanuSanal/piqx?style=for-the-badge&label=release&labelColor=111318&color=00965E)](https://github.com/SanuSanal/piqx/releases/latest)
![Android](https://img.shields.io/badge/Android-111318?style=for-the-badge&logo=android&logoColor=00F59B)
![Flutter](https://img.shields.io/badge/Flutter-111318?style=for-the-badge&logo=flutter&logoColor=00D2FF)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-00965E?style=for-the-badge&labelColor=111318)](LICENSE)

**[⬇ Download for Android](https://github.com/SanuSanal/piqx/releases/latest)** · **[Visit the site](https://sanusanal.github.io/piqx/)**

<img src="docs/assets/screen-home.jpg" alt="PiqX home screen with live football scores and upcoming fixtures" width="270">

</div>

## Built for match day

| | |
|---|---|
| ▶ **Live streams** | Tap **Football** or **Cricket** to open its streams inside the app, or **Watch Live** on a live football match. |
| 🪟 **Picture-in-picture** | Leave the app mid-match and the video follows you in a floating window (Android 8+). |
| ⚡ **Scores at a glance** | Scores, goalscorers and overs on the match cards, refreshed every 30 seconds during live play. Tap a card for the full match page on ESPN. |
| 📅 **Today's slate** | Live matches first, then what's coming up, then the results. |
| ↗ **Share the match** | Send friends the stream link, or the app if they don't have it yet. |
| 🌗 **Dark or light** | Dark by default, with a light theme one tap away. |
| 🔄 **In-app updates** | PiqX spots new releases and downloads the right APK for your phone. |

## Two sports, done properly

### ⚽ Football

- **Europe:** Champions League, Europa League, Premier League, La Liga, Serie A, Bundesliga, Ligue 1, Copa del Rey, Carabao Cup
- **Americas:** MLS, Leagues Cup, Concacaf Champions Cup, Campeones Cup
- **Asia:** Saudi Pro League, Saudi King's Cup, AFC Champions League Elite

### 🏏 Cricket

- **Internationals:** Tests, ODIs and T20Is involving the top ten men's sides
- **Leagues:** IPL, BBL, PSL, The Hundred, SA20, CPL, ILT20, MLC

## Up and running in a minute

1. **Download the APK** from the [latest release](https://github.com/SanuSanal/piqx/releases/latest). Most phones need the `arm64-v8a` file.
2. **Allow the install** if Android asks about unknown apps.
3. **Pick a sport**: open PiqX, tap **Football** or **Cricket**, and be watching before the next goal or wicket.

---

# Behind the scenes

## Scores

Scores come from ESPN's public scoreboard feeds ([`scores_repository.dart`](lib/data/scores_repository.dart)). No API key is needed. The app refreshes every 30 seconds while a match is live and every five minutes otherwise.

## Stream links

The stream page for each sport lives in [`docs/streams.json`](docs/streams.json), which GitHub Pages serves at `https://sanusanal.github.io/piqx/streams.json`:

```json
{
  "football": "https://example.com/football",
  "cricket": null
}
```

The app fetches it on every launch, so changing a link only needs a push to `main`, not a new release. Pages takes a minute or so to deploy. Use `null` while a sport has no stream; the stream screen then shows its placeholder. The app keeps the last links it fetched, so they still work when Pages can't be reached.

The same file says what the stream screen blocks. A toast tells the viewer each time something is:

```json
{
  "football": "https://example.com/football",
  "block": {
    "redirectsToOtherSites": true,
    "apiCalls": [
      { "host": "youtube.com", "query": { "xbot": "3" } }
    ]
  }
}
```

- `redirectsToOtherSites`: the stream page can't leave its own site. Subdomains count as the same site, so `www.youtube.com` may still go to `m.youtube.com`. Frames inside the page, where players often live, can still load from anywhere.
- `apiCalls`: `fetch`, `XMLHttpRequest` and `sendBeacon` calls to block. A call is blocked when it matches any rule. A rule matches when the call's host is `host` or a subdomain of it, and its query has every parameter in `query` with that value. Leave out `host` to match any host, or `query` to match every call to the host.

Leave out `block`, or any part of it, to block nothing.

## Development

```bash
flutter pub get
flutter test
flutter run
```

## Releases and in-app updates

Pushing a version tag builds signed release APKs and publishes them as a GitHub release (`.github/workflows/release.yml`):

```bash
git tag v1.1.0
git push origin v1.1.0
```

- The tag sets the version: `v1.2.3` becomes version name `1.2.3` and version code `10203`, so tags must keep increasing.
- Tags with a suffix (`v1.3.0-beta.1`) are published as pre-releases, which the in-app updater ignores.
- Each release has one APK per ABI: `piqx-v1.2.3-arm64-v8a.apk` (most phones), `-armeabi-v7a.apk` (older 32-bit phones) and `-x86_64.apk` (emulators). All three share the tag's version code.
- The app checks `releases/latest` on launch (it can be turned off in **App updates**). It downloads the APK for the phone's ABI and hands it to Android's installer.

### Signing

Every release must be signed with the same key, or installed copies can't update to it. The workflow reads these repository secrets:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | The release keystore (`.jks`), base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Key alias |
| `ANDROID_KEY_PASSWORD` | Key password |

For local release builds, put the same values in `android/key.properties`, with `storeFile` pointing at the keystore. That file and all keystores are git-ignored. Without them, release builds fall back to the debug key.

## Branding

The X in PiqX is the "vs" of every fixture, and the ball at its crossing is the live game. Logo masters, app icons and the [usage guidelines](branding/kit/GUIDELINES.md) live in `branding/kit/`. The landing page is in `docs/`.

## License

PiqX is free software under the [GNU General Public License v3.0](LICENSE). You can use, study, change and share it. If you distribute PiqX or a modified version, you must do so under the same license and make the source available.

The bundled fonts, Space Grotesk and Plus Jakarta Sans, are under the [SIL Open Font License](https://openfontlicense.org).

PiqX isn't affiliated with ESPN or any league, team or broadcaster. Stream pages belong to third parties.
