# Nummi — brand

Colours and geometry measured on the brand board (`Nummi logo.pdf`).

| Use | Ring | "n" | Text | Background |
|---|---|---|---|---|
| Light background | `#B8860B` | `#0F7C67` | `#14201C` | `#F6F5F0` |
| Dark background | `#E2B342` | `#3FD0A7` | `#F6F5F0` | `#14201C` |
| App icon | `#F3C14E` | `#FFFFFF` | — | `#0F7C67` |

* **Mark** (100 × 100 box): ring centre line radius 45.6, stroke 8.8; "n" stroke 8.4 with round
  caps, stem at x 36 from y 34.9 to 66.4, arch radius 15 centred at (51, 48), right leg at x 66.
* **Wordmark**: "nummi" in Outfit SemiBold (600), tracking −2.26 %, x-height 0.436 × ring diameter.
* **App icon**: ring diameter = 58.8 % of the icon side.

Files: `nummi-mark.svg`, `nummi-mark-dark.svg`, `nummi-icon.svg`, `nummi-icon-512.png` (store icon).
In the app the logo is drawn in code (`lib/brand.dart`); the Android launcher icon is the vector
`android/app/src/main/res/drawable/ic_launcher_foreground.xml`. `make_icons.py` regenerates the
PNG launcher icons for old Android versions, the Windows icon and these files.
