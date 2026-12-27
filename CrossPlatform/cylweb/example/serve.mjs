// [EN] Serves this folder's parent (cylweb) on this machine only, for hosts that cannot open the example from disk, such as
//      the Mini Program web-view: node example/serve.mjs
// [CN] 仅在本机提供 cylweb 目录，供无法从磁盘打开示例的宿主（如小程序 web-view）使用：node example/serve.mjs
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname, join, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8' };

export async function cylServe(port = 8765) {
  const server = createServer(async (request, response) => {
    try {
      const path = join(root, decodeURIComponent(new URL(request.url, 'http://x').pathname));
      if (!path.startsWith(root.endsWith(sep) ? root : root + sep)) throw new Error('outside');
      const file = await readFile(path);
      response.setHeader('content-type', types[extname(path)] ?? 'application/octet-stream');
      response.end(file);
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
