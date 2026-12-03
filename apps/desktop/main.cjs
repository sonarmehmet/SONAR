// SONAR masaüstü kabuğu: apps/web derlemesini (app/index.html) bir pencerede açar.
// Uygulama mantığı webdedir; burada yalnız pencere, tek örnek ve güvenli bağlantı yönetimi vardır.
const { app, BrowserWindow, Menu, shell } = require('electron');
const path = require('node:path');

function isHttp(url) {
  try {
    const p = new URL(url).protocol;
    return p === 'http:' || p === 'https:';
  } catch {
    return false;
  }
}

if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  let win = null;

  app.on('second-instance', () => {
    if (!win) return;
    if (win.isMinimized()) win.restore();
    win.focus();
  });

  app.whenReady().then(() => {
    Menu.setApplicationMenu(null);
    win = new BrowserWindow({
      width: 1280,
      height: 800,
      minWidth: 900,
      minHeight: 600,
      show: false,
      title: 'SONAR',
      autoHideMenuBar: true,
      webPreferences: { contextIsolation: true, nodeIntegration: false, sandbox: true },
    });
    win.once('ready-to-show', () => win.show());
    win.loadFile(path.join(__dirname, 'app', 'index.html'));

    // Uygulama bağlantıları (launchUrl) varsayılan tarayıcıda açılır; yalnız http/https.
    win.webContents.setWindowOpenHandler(({ url }) => {
      if (isHttp(url)) shell.openExternal(url);
      return { action: 'deny' };
    });
    // Pencere başka bir siteye gitmesin (yalnız yerel dosya).
    win.webContents.on('will-navigate', (event, url) => {
      if (url.startsWith('file://')) return;
      event.preventDefault();
      if (isHttp(url)) shell.openExternal(url);
    });
    // F11 tam ekran, F12 geliştirici araçları (menü kapalı olduğu için).
    win.webContents.on('before-input-event', (_event, input) => {
      if (input.type !== 'keyDown') return;
      if (input.key === 'F11') win.setFullScreen(!win.isFullScreen());
      if (input.key === 'F12') win.webContents.toggleDevTools();
    });
    win.on('closed', () => {
      win = null;
    });
  });

  app.on('window-all-closed', () => app.quit());
}
