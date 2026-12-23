# Mochi Terminal

A terminal with themes, backgrounds, typing sounds and a buddy for a cursor.

## Requirements
Apple Silicon Mac, macOS 13+, Xcode Command Line Tools (`xcode-select --install`), Node.

## Commands
    npm install
    npm start                              # build and open the app
    npm run dist                           # build dist/Mochi-Terminal-arm64.zip
    npm run site -- https://your-domain    # then upload site/

## How it fits together
- `native/main.swift` is the Mac window and runs your shell
- `index.html` draws the terminal (xterm.js), buddy, themes and sounds
- `shell/` tells the app whether each zsh command succeeded
- `scripts/web-shell.js` is the practice shell for the website demo

Sound credits are in `CREDITS.md`.
