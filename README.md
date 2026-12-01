# Acrylic for Spotify

A [Spicetify](https://spicetify.app) theme that gives the Spotify desktop app the Windows 11 **Acrylic** look: a heavily blurred, saturated backdrop of the current album art under translucent "glass" panels, hairline borders, Fluent-style controls, Segoe UI Variable, and the Windows 11 accent blue.

## What it changes

- **Backdrop**: the current track's cover art, blurred about 100px and saturated, with a dark tint and a very faint grain (about 2.5%, like Windows). It crossfades on every song change.
- **Panels**: the library, main view, right sidebar and player bar are translucent with 8px corners and 1px light strokes.
- **Window buttons**: Spotify's native minimize/maximize/close sit on an opaque dark block that CSS can't reach. The theme hides them and draws Windows 11 caption buttons instead, including the red close hover and the maximize/restore icon swap.
- **Controls**: round buttons (home, avatar, library +) and the search field use Fluent control fills. The search field gets an accent underline on focus.
- **Menus & dialogs**: a stronger acrylic surface with its own blur.
- **Accent**: `#60CDFF` replaces Spotify green.

## Install

Requirements: Windows 10/11 and the Spotify desktop app from [spotify.com](https://www.spotify.com/download/windows/). The Microsoft Store version can't be modified.

```powershell
git clone https://github.com/<you>/spicetify-acrylic
cd spicetify-acrylic
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

The installer:

1. finds Spotify,
2. finds Spicetify 2.36 or newer, or downloads the latest release to `%LOCALAPPDATA%\spicetify` (no admin rights needed),
3. copies `theme\Acrylic` into Spicetify's `Themes` folder, selects it, backs up Spotify, and applies the theme. Spotify restarts.

**After Spotify updates itself**, the theme disappears. Run `install.ps1` again; it detects the new version and takes a fresh backup.

Options: `-Spicetify <path>` uses a specific spicetify.exe, and `-NoRestart` applies without restarting Spotify.

## Customize

All the knobs are CSS variables at the top of `theme/Acrylic/user.css`:

| Variable | Default | Effect |
| --- | --- | --- |
| `--acrylic-blur` | `100px` | Backdrop blur radius |
| `--acrylic-saturate` | `1.8` | Backdrop color boost |
| `--acrylic-tint` | `rgba(30,30,30,.6)` | Darkening wash over the art |
| `--acrylic-noise-opacity` | `0.025` | Grain strength (`0` turns it off) |
| `--acrylic-panel` | `rgba(36,36,36,.34)` | Panel glass |
| `--acrylic-panel-strong` | `rgba(44,44,44,.82)` | Menus and dialogs |
| `--acrylic-accent` | `#60cdff` | Accent color |

Edit the copy in the repo and re-run `install.ps1`. Or edit `%APPDATA%\spicetify\Themes\Acrylic\user.css` directly and run `spicetify apply`.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

This restores vanilla Spotify and removes the theme. Spicetify itself stays installed.

## Notes

- Spotify always draws an opaque window, so true see-through-to-desktop acrylic isn't possible from CSS. The blurred cover art stands in for the desktop.
- The caption buttons rely on Spotify's internal window APIs (`ControlMessageAPI` / `FocusMainWindowAPI`). If a future Spotify build removes them, the theme keeps Spotify's native buttons.

## License

MIT
