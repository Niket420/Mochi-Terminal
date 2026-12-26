<p align="center">
  <img src="docs/logo.png" alt="Mochi Terminal logo" width="128">
</p>

<h1 align="center">Mochi Terminal</h1>

<p align="center"><b>A Mac terminal with a little life in it.</b><br>
Themes, backgrounds, typing sounds and a buddy for a cursor.</p>

<p align="center">
  <a href="https://niket420.github.io/Mochi-Terminal/"><b>Website</b></a> &nbsp;·&nbsp;
  <a href="#install"><b>Install</b></a> &nbsp;·&nbsp;
  <a href="https://github.com/Niket420/Mochi-Terminal/releases/latest"><b>Latest release</b></a>
</p>

<p align="center">
  <img src="docs/demo.gif" alt="Typing commands, changing the theme, buddy and background" width="720">
  <br><sub>Recorded in the browser demo.</sub>
</p>

## Install

Paste this into Terminal and press Return:

```bash
curl -fsSL https://niket420.github.io/Mochi-Terminal/install.sh | bash
```

For Apple Silicon Macs (M1 or newer) on macOS 13 or later. The app isn't notarised by Apple, so read the [install script](https://niket420.github.io/Mochi-Terminal/install.sh) first if you like.

## Features

| | |
|---|---|
| **Your shell** | The same zsh, commands and settings you already use |
| **Buddy** | Hops as you type and reacts when a command succeeds or fails. Upload your own if you like |
| **Looks** | Colour themes, built-in scenes or your own background image |
| **Sounds** | Mechanical keys, typewriter, machine gun and more, or silence |
| **Speed** | A native terminal drawn on the graphics chip |

Press <kbd>⌘</kbd> <kbd>,</kbd> in the app to open the settings.

## Build from source

You need Xcode Command Line Tools (`xcode-select --install`) and Node.

```bash
npm install
npm start          # build and open the app
```

| Command | What it does |
|---|---|
| `npm run dist` | Builds `dist/Mochi-Terminal-arm64.zip` |
| `npm run publish-site -- v0.3.0` | Releases the app and publishes the website |
| `npm run downloads` | Shows the download count for each version |

## How it fits together

| Path | Role |
|---|---|
| `native/main.swift` | The Mac window and the native terminal ([SwiftTerm](https://github.com/migueldeicaza/SwiftTerm)) running your shell |
| `index.html` | Wallpaper, buddy, settings and sounds. In the website demo it draws the terminal too (xterm.js) |
| `shell/` | Tells the app whether each zsh command succeeded |
| `scripts/web-shell.js` | The practice shell for the website demo |

## Credits

Sound and library credits are in [CREDITS.md](CREDITS.md).
