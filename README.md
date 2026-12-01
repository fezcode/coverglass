# Coverglass

**Your album art is the theme.** Coverglass is a [Spicetify](https://spicetify.app) theme for the Spotify desktop app. It puts the cover of whatever is playing behind the entire window, blurred into a soft wash of color, and lays Spotify's interface over it as frosted glass. Every song repaints the app.

![Coverglass running on Windows 11](docs/screenshot.png)

The glass follows the Windows 11 *Acrylic* material: blur, a tint layer and a barely visible grain, under translucent panels with hairline edges. It comes with Fluent-style controls, Segoe UI Variable, real Windows 11 caption buttons and the Windows accent blue.

## Features

- **Album-art backdrop**: the current cover, blurred about 100px and saturated, behind everything. It swaps on every track change (the image is preloaded, so it doesn't flash).
- **Frosted panels**: library, main view, right sidebar and player bar are translucent with 8px corners.
- **Windows 11 caption buttons**: Spotify's native minimize/maximize/close sit on an opaque block CSS can't reach, so Coverglass hides them and draws Fluent ones. You get the red close hover and the maximize/restore icon swap.
- **Fluent controls**: round icon buttons and the search pill use Windows' translucent control fills. Menus and dialogs get a stronger acrylic surface.
- **Accent**: `#60CDFF` (Windows 11 dark-mode blue) instead of Spotify green.

## Install

You need Windows 10 or 11 and the Spotify desktop app from [spotify.com](https://www.spotify.com/download/windows/). The Microsoft Store build is sandboxed and can't be themed.

```powershell
git clone https://github.com/fezcode/coverglass
cd coverglass
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Spotify restarts and Coverglass is on. If Spicetify isn't installed, the script fetches it for you (per-user, no admin). See below for exactly what it does.

Options: `-Spicetify <path>` uses a specific spicetify.exe, and `-NoRestart` applies without restarting Spotify.

**After a Spotify update** the theme disappears, because the update replaces the patched files. Run `install.ps1` again; it notices the new Spotify version and re-patches it.

## How it gets loaded

Spotify has no theme support, but its desktop app is a web app running in an embedded Chromium (CEF). The entire interface, meaning its HTML, CSS and JavaScript, ships in one zip archive:

```
%APPDATA%\Spotify\Apps\xpui.spa      <- a renamed .zip
```

[Spicetify](https://github.com/spicetify/cli) is a command-line tool that patches that archive. Coverglass is a Spicetify theme, which means a folder with three files that Spicetify knows how to inject:

| File | Injected as | Does |
| --- | --- | --- |
| `color.ini` | CSS variables (`--spice-*`) | Base color scheme; Spicetify also maps Spotify's hard-coded colors onto these |
| `user.css` | `<link>` in `index.html` | All the glass styling |
| `theme.js` | `<script>` in `index.html` | Reads the playing track's cover, swaps the backdrop, draws the caption buttons |

What happens when you run `install.ps1`:

1. **Find Spotify** at `%APPDATA%\Spotify`.
2. **Find Spicetify 2.36+**. If it's missing or too old, the script downloads the latest release from GitHub into `%LOCALAPPDATA%\spicetify`.
3. **Copy the theme** to `%APPDATA%\spicetify\Themes\Coverglass`, which is where Spicetify looks for themes.
4. **Select it** with `spicetify config current_theme Coverglass color_scheme Dark inject_css 1 replace_colors 1 inject_theme_js 1`.
5. **Back up, then apply**:
   - `spicetify backup` saves an untouched copy of `xpui.spa` and preprocesses it. Among other things, this exposes Spotify's internal APIs as the global `Spicetify` object.
   - `spicetify apply` writes the theme into the bundle and restarts Spotify.

At runtime `theme.js` waits for that `Spicetify` object, then:

- **Backdrop**: subscribes to `Spicetify.Player`'s `songchange` event and sets the cover URL as the `--cg-image` CSS variable. A fixed, blurred `body::before` layer in `user.css` paints it.
- **Caption buttons**: tells Spotify's native shell to hide its window buttons (`ControlMessageAPI` â†’ `setButtonsVisibility`) and wires the replacement buttons to `FocusMainWindowAPI`'s window-state client (minimize / maximize / restore / close).
  - Hidden native buttons still claim the top-right corner in Windows' hit-test, which would swallow hover. So the theme also pins Spotify's native title-bar height to 1px (`updateTitlebarHeight`), and re-pins it whenever Spotify resets it on startup or zoom.
  - If those internal APIs ever disappear, it leaves Spotify's native buttons alone.

Nothing runs outside Spotify. There's no background process, no DLL injection, and nothing on the network beyond the cover images Spotify already loads.

## Customize

Every knob is a CSS variable at the top of `theme/Coverglass/user.css`:

| Variable | Default | Effect |
| --- | --- | --- |
| `--cg-blur` | `100px` | How soft the album art gets |
| `--cg-saturate` | `1.8` | Color boost on the art |
| `--cg-tint` | `rgba(30,30,30,.6)` | Darkening wash over the art (raise alpha for more contrast) |
| `--cg-noise-opacity` | `0.025` | Grain strength (`0` turns it off) |
| `--cg-panel` | `rgba(36,36,36,.34)` | Panel glass |
| `--cg-panel-strong` | `rgba(44,44,44,.82)` | Menus and dialogs |
| `--cg-accent` | `#60cdff` | Accent color |

Edit, then re-run `install.ps1`. For quick experiments you can edit `%APPDATA%\spicetify\Themes\Coverglass\user.css` directly and run `spicetify apply`.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

This restores the original `xpui.spa` from Spicetify's backup and removes the theme folder. Spicetify itself stays installed.

## Limitations

- **Not true see-through glass.** Spotify always draws its window solid, so nothing behind the window can show through. The blurred album art plays that role, and that's the point of the theme.
- **Re-run after Spotify updates** (see above).
- **Windows-focused.** The styling works wherever Spicetify does, but the caption buttons are only drawn on Windows.

## License

MIT
