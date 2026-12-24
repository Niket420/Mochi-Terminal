<p align="center">
  <img src="docs/logo.png" alt="Mochi Terminal logo" width="128">
</p>

<h1 align="center">Mochi Terminal</h1>

<p align="center">A Mac terminal with themes, backgrounds, typing sounds and a buddy for a cursor.</p>

<p align="center">
  <img src="docs/demo.gif" alt="Typing commands, changing the theme, buddy and background" width="720">
</p>

<p align="center"><sub>Recorded in the browser demo, which runs the app's own interface.</sub></p>

## Install
    curl -fsSL https://niket420.github.io/terminal-UI/install.sh | bash

Apple Silicon Macs on macOS 13 or later.

## Requirements
Apple Silicon Mac, macOS 13+, Xcode Command Line Tools (`xcode-select --install`), Node.

## Commands
    npm install
    npm start                              # build and open the app
    npm run dist                           # build dist/Mochi-Terminal-arm64.zip
    npm run publish-site                   # build and put the website on GitHub Pages

## How it fits together
- `native/main.swift` is the Mac window and runs your shell
- `index.html` draws the terminal (xterm.js), buddy, themes and sounds
- `shell/` tells the app whether each zsh command succeeded
- `scripts/web-shell.js` is the practice shell for the website demo

Sound credits are in `CREDITS.md`.
