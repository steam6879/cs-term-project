const fs = require('fs'), path = require('path');
const md = require('markdown-it')({ html: true, typographer: false });
md.use(require('@vscode/markdown-it-katex').default, { throwOnError: true });
// markdown-it은 기본적으로 file: 링크를 거부하므로, 로컬 그림 경로(file://)만 허용
const defaultValidateLink = md.validateLink;
md.validateLink = (url) => /^file:\/\//i.test(url) || defaultValidateLink(url);
const [, , src, out] = process.argv;  // node build.js ../REPORT_DRAFT.md report.html
let text = fs.readFileSync(src, 'utf8').replace(/\.\.\/starter_code\/figures\//g, 'file://' + path.resolve(path.dirname(src), '../starter_code/figures') + '/');
// 플러그인이 쓰는 KaTeX와 같은 버전의 CSS를 사용 (버전이 다르면 ≠ 같은 기호가 어긋남)
const pluginDir = path.dirname(require.resolve('@vscode/markdown-it-katex/package.json'));
const katexCss = path.join(path.dirname(require.resolve('katex/package.json', { paths: [pluginDir] })), 'dist/katex.min.css');
const body = md.render(text);
const html = `<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8">
<link rel="stylesheet" href="file://${katexCss}">
<style>
@page { size: A4; margin: 18mm 16mm 18mm 16mm; }
body { font-family: 'NanumGothic', 'Nanum Gothic', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif; font-size: 10.5pt; line-height: 1.6; color: #111; }
h1 { font-size: 19pt; margin: 0 0 4pt; }
h2 { font-size: 14.5pt; border-bottom: 1.5px solid #333; padding-bottom: 3pt; margin-top: 20pt; break-after: avoid; }
h3 { font-size: 12pt; margin-top: 14pt; break-after: avoid; }
p, li { orphans: 3; widows: 3; }
table { border-collapse: collapse; width: 100%; margin: 6pt 0 10pt; font-size: 9pt; break-inside: avoid; }
th, td { border: 1px solid #999; padding: 3pt 5pt; vertical-align: top; }
th { background: #eee; }
img { display: block; max-width: 100%; margin: 6pt auto 10pt; break-inside: avoid; }
blockquote { margin: 6pt 0; padding: 4pt 10pt; border-left: 3px solid #999; color: #444; background: #f7f7f7; }
pre { background: #f5f5f5; padding: 6pt 8pt; font-size: 7.6pt; line-height: 1.35; white-space: pre-wrap; break-inside: avoid; }
code { font-family: 'NanumGothicCoding', monospace; font-size: 0.92em; }
hr { border: none; border-top: 1px solid #ccc; margin: 14pt 0; }
.katex { font-size: 1.05em; }
.katex-display { margin: 6pt 0; overflow: hidden; }
</style></head><body>${body}</body></html>`;
fs.writeFileSync(out, html);
console.log('html written', html.length);
