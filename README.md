# Mochi Terminal

A terminal with themes, backgrounds, typing sounds and a buddy for a cursor.

## Run from source (Mac)
    npm install
    npm start

## Build the app
    npm run dist      # creates dist/*.dmg for this Mac's chip

## How it fits together
- `main.js` runs your shell (node-pty)
- `preload.js` is the only link between the shell and the window
- `index.html` draws the terminal (xterm.js), buddy, themes and sounds
- `shell/` tells the app whether each zsh command succeeded

Sound credits are in `CREDITS.md`.
