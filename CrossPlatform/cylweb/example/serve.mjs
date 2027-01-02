// [EN] Serves this folder's parent (cylweb) on this machine only, for hosts that cannot open the example from disk, such as
//      the Mini Program web-view: node example/serve.mjs
// [CN] 仅在本机提供 cylweb 目录，供无法从磁盘打开示例的宿主（如小程序 web-view）使用：node example/serve.mjs
import { createServer } from 'node:http';
import { readFile, readdir } from 'node:fs/promises';
import { extname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8' };

// [EN] The files a server offers: every file under `dirs` of this folder, listed once at start, keyed by its URL path (`/src/x.js`).
//      A request names a key of this map, never a file system path, so `..` in a request cannot leave the folder.
// [CN] 服务器提供的文件：本目录下 `dirs` 中的每个文件，启动时列出一次，以其 URL 路径（如 `/src/x.js`）为键。请求只能指定映射中的键，
//      而不能指定文件系统路径，因此请求中的 `..` 无法离开本目录。
export async function cylStaticFiles(dirs = ['src', 'example']) {
  const files = new Map();
  const walk = async (dir) => {
    for (const entry of await readdir(join(root, dir), { withFileTypes: true })) {
      if (entry.isDirectory()) await walk(`${dir}/${entry.name}`);
      else if (entry.isFile()) files.set(`/${dir}/${entry.name}`, join(root, dir, entry.name));
    }
  };
  for (const dir of dirs) await walk(dir);
  return files;
}

export async function cylServe(port = 8765) {
  const files = await cylStaticFiles();
  const server = createServer(async (request, response) => {
    const path = new URL(request.url, 'http://x').pathname;
    try {
      const file = files.get(path);
      if (file === undefined) throw new Error('not served');
      const body = await readFile(file);
      response.setHeader('content-type', types[extname(path)] ?? 'application/octet-stream');
      response.end(body);
    } catch {
      response.statusCode = 404;
      response.end();
    }
  });
  await new Promise((resolve, reject) => server.once('error', reject).listen(port, '127.0.0.1', resolve));
  return server;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  await cylServe();
  console.log('http://127.0.0.1:8765/example/index.html');
}
