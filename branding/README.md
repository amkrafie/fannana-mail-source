# Fannana Mail brand assets

Fannana Mail wears Fannana's brand (HebasBrush `docs/DESIGN.md`): the owner's
original «فنانة» brush logo, one logo everywhere, on Fannana's tokens.

| File | What it is |
| --- | --- |
| `logo-path.txt` | The logo traced to a vector path (1440×1282 units) from HebasBrush `frontend/site/assets/brand/fannana-original-720.webp`. |
| `icon_catalog.py` | The 30 app icons (5 drawings × 6 colourways) the app can switch to, as SVG. The same file, word for word, is HebasBrush `mobile/scripts/icon_catalog.py`; change both together. |
| `make_svgs.py` | Draws the SVGs below from that path, the catalogue and the tokens. |
| `app-icon.svg`, `app-icon-rounded.svg`, `app-icon-foreground.svg` | The app icon: the logo as the picture on a postage stamp (perforated paper, gold frame, tilted 6°) on the artist app's plum, so it is told apart from «فنانة للأعمال» (a makeup case) on the same phone. |
| `logo.svg` | The logo alone (launch and sign-in screens, on cream). |
| `wordmark-dark.svg`, `wordmark-light.svg` | Logo + "Fannana Mail" in Cormorant Garamond italic, Fannana's English brand line. |
| `make_platform_assets.py`, `render.mjs` | Write every iOS, Android, web and in-app asset from the SVGs. |
| `make_app_icons.py`, `render-icons.mjs` | Write the 29 icons besides the default for iOS (`AppIcon-<id>.appiconset`) and Android (an `activity-alias` per icon in the manifest, its icons at xxxhdpi), the picker's pictures (`assets/images/app_icons/`) and its Dart list (`app_icon_catalog.dart`). |

Regenerate after changing the logo or a colour:

```bash
python3 branding/make_svgs.py
NODE_PATH=$(npm root -g) python3 branding/make_platform_assets.py   # needs Playwright + ImageMagick
NODE_PATH=$(npm root -g) python3 branding/make_app_icons.py         # the icons she can switch to
```

## Colours (Fannana tokens)

| Use in the app | Token | Hex |
| --- | --- | --- |
| Accent: links, focus, selection, unread dot (`AppColor.primaryColor`) | `--rose-deep` | `#82485D` |
| Main button: Compose (`AppColor.colorComposeButton`) | `--brown` | `#412D20` |
| Selected / tint backgrounds | rose tint | `#F5E8EC` |
| Launch and sign-in ground (`AppColor.fannanaCream`) | `--cream` | `#F4EBE1` |
| Icon ground | plum (apps.js) | `#372530` |
| Logo | the logo's rose | `#D6908A` |
| Icon: stamp paper / picture ground | `--paper` / `--cream` | `#FFFCF7` / `#F4EBE1` |
| Icon: the logo on the stamp | `--rose-deep` | `#82485D` |
| Icon: stamp frame | `--gold` | `#C9A662` |
| Wordmark text | `--plum` | `#2B1A24` |

Cormorant Garamond is under the SIL Open Font License.

## Switching the app icon

Settings → «أيقونة التطبيق» shows the catalogue's 30 icons; a tap switches
the home-screen icon through the `net.fannana.mail/app_icon` channel
(`AppDelegate.swift`: `setAlternateIconName`; `AppIconChannel.kt`: enables
that icon's launcher alias and disables the rest). The default, `stamp-plum`,
is the primary icon. The owner wants the choice for Pro artists, but Mailflare
has no link to Fannana's plans, so `appIconPickerEnabled`
(`app_icon_channel.dart`) opens it to every mailbox until there is one.
iOS shows its own alert after each switch; an Android launcher can take a few
seconds, and some drop a shortcut pinned with the old icon.

## Search names

Owner, 2026-10-27: «I wanna be able to search in both Arabic and English and
have the app show up». The home-screen name follows the phone's language:
"Fannana Mail" on a phone set to English, «بريد فنانة» on every other, as for
«فنانة للأعمال» and «فنانة» (`ios/Runner/<lang>.lproj/InfoPlist.strings`;
Android `values/` Arabic and `values-en/` English `app_name`). Phone search matches that name, so the other
language is added:

- **iPhone:** `AppDelegate.swift` indexes one Core Spotlight item at launch
  with both names and their spellings (`Info.plist` `FannanaSearchKeywords`);
  it shows the app and opens it.
- **Android:** a static shortcut labelled with both names (`res/xml/shortcuts.xml`,
  `app_search_names`) on every launcher alias (`make_app_icons.py` writes
  them), for launchers that search shortcuts, such as Pixel's. Best effort.

`python3 branding/check_search_names.py` checks that all of it agrees.
