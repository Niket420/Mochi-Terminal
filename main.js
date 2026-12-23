const { app, BrowserWindow } = require('electron');
const path = require('node:path');
const os = require('node:os');
const pty = require('node-pty');

// zsh can't read files inside the packaged archive, so use the unpacked copy
const shellDir = path.join(__dirname, 'shell').replace('app.asar', 'app.asar.unpacked');

function startShell(cols, rows) {
  const shell = process.env.SHELL || '/bin/zsh';
  const env = { ...process.env, TERM:'xterm-256color', COLORTERM:'truecolor', TERM_PROGRAM:'Mochi' };
  env.LANG ||= 'en_US.UTF-8';                       // apps opened from Finder have no locale
  if (shell.endsWith('zsh')) {                      // load our hook first, then the user's own settings
    env.MOCHI_ZDOTDIR = env.ZDOTDIR || os.homedir();
    env.ZDOTDIR = shellDir;
  }
  return pty.spawn(shell, ['-l'], { name:'xterm-256color', cols, rows, cwd:os.homedir(), env });
}

function createWindow() {
  const win = new BrowserWindow({
    width:1000, height:650, minWidth:600, minHeight:360, backgroundColor:'#14112b',
    titleBarStyle:'hiddenInset',                          // no grey title bar, just the window buttons
    webPreferences:{ preload:path.join(__dirname, 'preload.js') },
  });
  const page = win.webContents;
  page.on('will-navigate', e => e.preventDefault());      // dropping a file must not replace the terminal
  page.setWindowOpenHandler(() => ({ action:'deny' }));

  let shell;
  const stop = () => { shell?.kill(); shell = null; };
  page.ipc.on('start', (_, cols, rows) => {
    stop();                                               // a reload gets a fresh shell
    const mine = shell = startShell(cols, rows);
    mine.onData(data => { if (shell === mine && !win.isDestroyed()) page.send('data', data); });
    mine.onExit(() => { if (shell === mine && !win.isDestroyed()) win.close(); });
  });
  page.ipc.on('input', (_, data) => shell?.write(data));
  page.ipc.on('resize', (_, cols, rows) => shell?.resize(cols, rows));
  win.on('closed', stop);
  win.loadFile('index.html');
}

app.whenReady().then(() => {
  if (!app.isPackaged) app.dock?.setIcon(path.join(__dirname, 'build', 'icon.png'));
  createWindow();
});
app.on('activate', () => { if (!BrowserWindow.getAllWindows().length) createWindow(); });
app.on('window-all-closed', () => { if (process.platform !== 'darwin') app.quit(); });
