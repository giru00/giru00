// index.html 안의 <style id="tailwind-css"> 블록을 다시 만듭니다.
//   HTML 에서 Tailwind 클래스를 추가·변경했다면 실행하세요:  node tools/build-css.mjs
//   (인터넷에서 tailwindcss@3.4.17 을 npx 로 받아 씁니다. 결과는 index.html 에 바로 들어갑니다)
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const htmlPath = join(root, 'index.html');
const dir = mkdtempSync(join(tmpdir(), 'tw-'));
try {
  const input = join(dir, 'input.css');
  const output = join(dir, 'out.css');
  writeFileSync(input, '@tailwind base;\n@tailwind components;\n@tailwind utilities;\n');
  execFileSync('npx', ['-y', 'tailwindcss@3.4.17', '--content', htmlPath, '-i', input, '-o', output, '--minify'], { stdio: 'inherit' });
  const css = readFileSync(output, 'utf8').trim();
  const html = readFileSync(htmlPath, 'utf8');
  const re = /(<style id="tailwind-css">)[\s\S]*?(<\/style>)/;
  if (!re.test(html)) throw new Error('index.html 에 <style id="tailwind-css"> 블록이 없습니다');
  writeFileSync(htmlPath, html.replace(re, (_, open, close) => `${open}\n${css}\n  ${close}`));
  console.log(`tailwind-css 블록 갱신 (${css.length} bytes)`);
} finally {
  rmSync(dir, { recursive: true, force: true });
}
