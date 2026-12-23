// the only things the page is allowed to do with the real computer
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('shell', {
  start:  (cols, rows) => ipcRenderer.send('start', cols, rows),
  write:  data => ipcRenderer.send('input', data),
  resize: (cols, rows) => ipcRenderer.send('resize', cols, rows),
  onData: fn => ipcRenderer.on('data', (_, data) => fn(data)),
});
