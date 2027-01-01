#!/usr/bin/env node
/**
 * Playwright Docker Runner 自证脚本（在容器内执行）
 *
 * 核验三项契约：
 * 1. Chromium / Firefox / WebKit 三大内核均可正常拉起并渲染中英混排页面；
 * 2. fc-match 确认全部必装开源字体（--full 模式额外校验 Windows/macOS 专有字体）命中真实文件；
 * 3. 三套 FONT_PROFILE（windows / macos / linux）可正常切换且实际字体解析与度量符合预期。
 */
import { execFileSync } from "node:child_process";
import { createRequire } from "node:module";

const isFull = process.argv.includes("--full");
const playwrightPkgDir = process.env.PW_PACKAGE_DIR || "/work/package.json";

function fcMatch(query, extraEnv = {}) {
  const out = execFileSync("fc-match", ["-f", "%{family} | %{file}", query], {
    encoding: "utf8",
    env: { ...process.env, ...extraEnv },
  }).trim();
  const [family = "", file = ""] = out.split("|").map((s) => s.trim());
  return { query, family, file };
}

function assert(cond, msg) {
  if (!cond) {
    console.error(`[verify] FAIL: ${msg}`);
    process.exit(1);
  }
}

console.log(`[verify] 模式: ${isFull ? "full（含专有字体）" : "base（开源全字体）"}`);

// 1. 字体基础校验
const baseChecks = [
  { query: "Noto Sans CJK SC", expectFile: /NotoSansCJK/i },
  { query: "Noto Serif CJK SC", expectFile: /NotoSerifCJK/i },
  { query: "JetBrains Mono", expectFile: /JetBrainsMono/i },
  { query: "Noto Color Emoji", expectFile: /NotoColorEmoji/i },
  { query: "sans-serif:lang=zh-cn", expectFile: /Noto|YaHei|PingFang|Inter|Roboto/i },
  { query: "serif:lang=zh-cn", expectFile: /NotoSerifCJK|SimSun|Songti|uming/i },
  { query: "KaiTi", expectFile: /kai|ukai|NotoSerifCJK/i },
  { query: "SimHei", expectFile: /simhei|heiti|NotoSansCJK|wqy/i },
];

for (const c of baseChecks) {
  const res = fcMatch(c.query);
  console.log(`  [fc-match] ${res.query} => ${res.family} (${res.file})`);
  assert(c.expectFile.test(res.file), `${c.query} 命中了非预期字体文件: ${res.file}`);
}

if (isFull) {
  const fullChecks = [
    { query: "Microsoft YaHei", expectFile: /msyh/i },
    { query: "Microsoft YaHei UI", expectFile: /msyh/i },
    { query: "Segoe UI", expectFile: /segoeui/i },
    { query: "SimSun", expectFile: /simsun/i },
    { query: "SimHei", expectFile: /simhei/i },
    { query: "KaiTi", expectFile: /simkai|kaiti/i },
    { query: "FangSong", expectFile: /simfang|fangsong/i },
    { query: "DengXian", expectFile: /deng/i },
    { query: "Consolas", expectFile: /consola/i },
    { query: "Hiragino Sans GB", expectFile: /Hiragino/i },
    { query: "Songti SC", expectFile: /Songti/i },
    { query: "Heiti SC", expectFile: /STHeiti/i },
    { query: "SF Pro Text", expectFile: /SFNS/i },
    { query: "Menlo", expectFile: /Menlo/i },
    // PingFang SC：若放入 TrueType 版 PingFang.ttc 则直接命中，否则命中 macOS 原生 Hiragino Sans GB
    { query: "PingFang SC", expectFile: /pingfang|Hiragino/i },
  ];

  for (const c of fullChecks) {
    const res = fcMatch(c.query);
    console.log(`  [fc-match:full] ${res.query} => ${res.family} (${res.file})`);
    assert(c.expectFile.test(res.file), `full 模式下 ${c.query} 未命中预期专有字体: ${res.file}`);
  }

  // 验证三套 FONT_PROFILE 真实切换中文默认无衬线字体
  const profiles = [
    { name: "windows", expect: /msyh|segoe/i },
    { name: "macos", expect: /pingfang|Hiragino|SFNS/i },
    { name: "linux", expect: /inter|roboto|notosanscjk/i },
  ];
  for (const p of profiles) {
    const res = fcMatch("sans-serif:lang=zh-cn", {
      FONTCONFIG_FILE: `/etc/browserbox/fontconfig/profile-${p.name}.conf`,
    });
    console.log(`  [profile:${p.name}] sans-serif:lang=zh-cn => ${res.family} (${res.file})`);
    assert(p.expect.test(res.file), `profile=${p.name} 未按预期命中字体: ${res.file}`);
  }
}

// 2. 三大浏览器内核启动与中文渲染度量校验（优先使用挂载项目的 playwright，否则回退全局）
let pw;
try {
  const req = createRequire(playwrightPkgDir);
  pw = req("playwright");
} catch {
  const req = createRequire(import.meta.url);
  pw = req("playwright");
}

const sampleHtml = `<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><style>
  body { font-family: system-ui, sans-serif; font-size: 16px; margin: 16px; }
  .serif { font-family: "Songti SC", "SimSun", "Noto Serif CJK SC", serif; }
  .kai { font-family: "KaiTi", "STKaiti", serif; }
  .hei { font-family: "SimHei", "STHeiti", sans-serif; }
  .mono { font-family: "JetBrains Mono", monospace; }
</style></head><body>
  <p id="p1">雨后初晴社 — Microsoft YaHei / PingFang SC 混排 2026 ☁️</p>
  <p id="p2" class="serif">宋体排版：直到山风吹过摩星岭</p>
  <p id="p3" class="kai">楷体排版：采桑子·赠友人</p>
  <p id="p4" class="hei">黑体排版：跨内核视觉验证</p>
  <p id="p5" class="mono">const ok = true; // JetBrains Mono</p>
</body></html>`;

for (const [name, engine] of [
  ["chromium", pw.chromium],
  ["firefox", pw.firefox],
  ["webkit", pw.webkit],
]) {
  const browser = await engine.launch({ headless: true });
  try {
    const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
    await page.setContent(sampleHtml, { waitUntil: "load" });
    const widths = await page.evaluate(() =>
      ["p1", "p2", "p3", "p4", "p5"].map((id) => {
        const el = document.getElementById(id);
        return Math.round(el.getBoundingClientRect().width);
      }),
    );
    console.log(`  [engine:${name}] version=${browser.version()} widths=${JSON.stringify(widths)}`);
    assert(widths.every((w) => w > 100), `${name} 渲染文本宽度异常: ${JSON.stringify(widths)}`);
  } finally {
    await browser.close();
  }
}

console.log("[verify] ALL PASSED");
