// [EN] The smallest DevTools-protocol driver the browser test needs: a static server over this folder, a headless Chromium, mouse,
//      keys and emulated media. [CN] 浏览器测试所需的最小 DevTools 协议驱动：本目录的静态服务器、无界面 Chromium、鼠标、键盘与媒体模拟。
import { createServer } from 'node:http';
import { existsSync } from 'node:fs';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { spawn } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { cylStaticFiles } from '../example/serve.mjs';

export function cylBrowserPath() {
  return [process.env.CYL_BROWSER,
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
    'C:/Program Files/Google/Chrome/Application/chrome.exe',
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/usr/bin/google-chrome', '/usr/bin/chromium'].find((path) => path && existsSync(path));
}

export async function cylOpenBrowser(body) {
  const files = await cylStaticFiles();
  const server = createServer(async (request, response) => {
    const path = new URL(request.url, 'http://x').pathname;
    if (path === '/') {
      response.setHeader('content-type', 'text/html');
      response.end(`<!doctype html><meta name="color-scheme" content="light dark"><style>body{margin:40px;display:flex;flex-direction:column;align-items:flex-start;gap:40px;font:16px sans-serif}</style>${body}<script src="/src/cyl_glass_hover.js"></script><script src="/src/cyl_animated_item.js"></script>`);
      return;
    }
    try {
      const file = files.get(path);
      if (file === undefined) throw new Error('not served');
      const bytes = await readFile(file);
      response.setHeader('content-type', path.endsWith('.js') ? 'text/javascript' : path.endsWith('.html') ? 'text/html' : 'application/octet-stream');
      response.end(bytes);
    } catch {
      response.statusCode = 404;
      response.end();
    }
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const profile = await mkdtemp(join(tmpdir(), 'cyl-web-'));
  const browser = spawn(cylBrowserPath(), ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run',
    // [EN] Without extensions: those installed on the machine reach a fresh profile too, and their welcome tabs hide the test page.
    // [CN] 禁用扩展：本机安装的扩展也会进入新配置文件，其欢迎页会盖住测试页。
    '--disable-extensions', '--disable-sync',
    '--window-size=900,800', '--hide-scrollbars', 'about:blank'], { stdio: 'ignore' });
  let endpoint;
  for (let i = 0; i < 600 && !endpoint; i++) {
    await new Promise((resolve) => setTimeout(resolve, 100));
    try {
      const [port, path] = (await readFile(join(profile, 'DevToolsActivePort'), 'utf8')).split('\n');
      if (path) endpoint = `ws://127.0.0.1:${port}${path}`;
    } catch { /* not yet */ }
  }
  // [EN] A failed start must not leave the browser and the server holding the test process open. [CN] 启动失败时不能让浏览器与服务器挂住测试进程。
  const abort = () => { browser.kill(); server.closeAllConnections(); server.close(); };
  if (!endpoint) { abort(); throw new Error('the browser did not open its DevTools port'); }
  const socket = new WebSocket(endpoint);
  await new Promise((resolve, reject) => { socket.onopen = resolve; socket.onerror = reject; });
  const pending = new Map();
  let id = 0;
  socket.onmessage = ({ data }) => {
    const message = JSON.parse(data);
    const waiting = pending.get(message.id);
    if (!waiting) return;
    pending.delete(message.id);
    message.error ? waiting.reject(new Error(message.error.message)) : waiting.resolve(message.result);
  };
  let sessionId;
  const send = (method, params = {}) => new Promise((resolve, reject) => {
    pending.set(++id, { resolve, reject });
    socket.send(JSON.stringify({ id, method, params, sessionId }));
  });
  const { targetId } = await send('Target.createTarget', { url: 'about:blank' });
  ({ sessionId } = await send('Target.attachToTarget', { targetId, flatten: true }));
  const run = async (expression) => {
    const { result, exceptionDetails } = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
    return result.value;
  };
  await send('Page.enable');
  await send('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/` });
  const ready = run(`new Promise((resolve, reject) => { let tries = 0; const check = () => customElements.get('cyl-animated-item') ? resolve(true)
    : ++tries > 100 ? reject(new Error('cyl-animated-item not defined')) : setTimeout(check, 50); check(); })`);
  await ready.catch((error) => { socket.close(); abort(); throw error; });
  let held = 0;
  return {
    run,
    async mouse(type, x, y, buttons) {
      if (type === 'mousePressed') held = 1;
      if (type === 'mouseReleased') held = 0;
      await send('Input.dispatchMouseEvent', { type, x, y, button: type === 'mouseMoved' && !held ? 'none' : 'left', buttons: buttons ?? held, clickCount: 1 });
    },
    async key(key) {
      const code = key === ' ' ? 'Space' : key;
      const windowsVirtualKeyCode = key === ' ' ? 32 : 13;
      await send('Input.dispatchKeyEvent', { type: 'keyDown', key, code, windowsVirtualKeyCode, text: key === 'Enter' ? '\r' : key });
      await send('Input.dispatchKeyEvent', { type: 'keyUp', key, code, windowsVirtualKeyCode });
    },
    media(features) {
      return send('Emulation.setEmulatedMedia', { features: Object.entries(features).map(([name, value]) => ({ name, value })) });
    },
    async screenshot() {
      return Buffer.from((await send('Page.captureScreenshot')).data, 'base64');
    },
    async navigate(path) {
      await run('window.cylOld = true');
      await send('Page.navigate', { url: new URL(path, `http://127.0.0.1:${server.address().port}`).href });
      // [EN] Until the new page has loaded: a busy machine can take longer than any fixed wait. [CN] 等待新页面加载完成：机器繁忙时固定等待可能不够。
      for (let i = 0; i < 100; i++) {
        await new Promise((resolve) => setTimeout(resolve, 100));
        if (await run(`document.readyState === 'complete' && !window.cylOld`).catch(() => false)) break;
      }
    },
    async close() {
      try { sessionId = undefined; await send('Browser.close'); } catch { browser.kill(); }
      socket.close();
      server.close();
      await new Promise((resolve) => setTimeout(resolve, 500));
      await rm(profile, { recursive: true, force: true }).catch(() => {});
    },
  };
}
