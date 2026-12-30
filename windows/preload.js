'use strict';
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('tsuxray', {
  call: (method, argsJson) => ipcRenderer.invoke('bridge', method, argsJson),
});
