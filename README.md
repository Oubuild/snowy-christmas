# 圣诞树 · 完整扒站存档

仓库：https://github.com/Oubuild/snowy-christmas
原作者：[@DongQingAsk](https://x.com/DongQingAsk)（Grok App Builder 项目，仅作技术研究与离线存档）
来源：<https://dongqingshengdan.grok.me/>，项目 ID `01a26d78-e2f4-76c3-bb47-6b2df4cca552`

扒取时间：2026-12-13。**已离线验证**：全站零外部依赖（字体、背景图、音频全部内联），`christmas.html` 单文件双击即可完整运行。外壳页 `index.html` 用的是绝对路径 `/assets/...`，必须经本地 HTTP 服务从**根路径**打开。

## 怎么跑

```bash
open christmas.html                       # ★ 单文件，双击即可，场景本体
python3 -m http.server 8899 &
open http://127.0.0.1:8899/               # 外壳（React + iframe），就是线上那个页面
```

- 外壳页必须走 `/`，**不能**访问 `/index.html`：TanStack Router 只注册了 `/` 一条路由，指向 `/index.html` 会返回 `Not Found`；`file://` 打开同理（iframe 的 `/christmas.html` 会被解析成磁盘根目录）。
- 线上站点会多两个请求：`grok.com/.../extensions.js` 和 Grok 的 remix-eligibility 统计接口，都已从 `index.html` 里删掉（原样保留在 `index.remote.html`）。它们只影响 Grok 平台侧的统计/二次创作按钮，与画面无关。

## 公开部署

**地址：<https://oubuild.github.io/snowy-christmas/>**（公开仓库，GitHub Pages，源为 `gh-pages` 分支）

```bash
./scripts/build-gh-pages.sh   # 从 main 生成 gh-pages 并推送
```

`gh-pages` 分支上只有 4 个文件：`index.html`、`christmas.html`、`favicon.svg`、`og.jpg`，其中 **`index.html` 就是 `christmas.html` 的副本**——公开入口直接发场景本体，不套外壳。

原因：外壳页的路由水合依赖 Grok 预览域名的前缀重写。bundle 里写死了 hostname 白名单（`preview.grok.genai.mil` 等），只有命中时才会把 `<repo>/` 前缀剥掉；挂在 `oubuild.github.io/<repo>/` 子路径下时重写函数返回 `undefined`，路由匹配不上，水合后整页变成路由的 `Not Found`。所以 `assets/` 里那 450 KB 框架产物在 gh-pages 上无用，未发布；想用外壳只能自己改路由前缀逻辑。

效果等价：外壳本身没有可见 UI，只是一个全屏 `<iframe>`，场景本体直接当入口页反而少一层嵌套，全屏、音频、拖拽旋转都一样工作。

## 文件结构

```
index.html               本地版外壳（= 线上 index.html 去掉 grok 脚本）
index.remote.html        线上 index.html 原始字节
christmas.html           场景本体，单文件自包含 ★
assets/
  index-DhpuoruA.js      431 KB  React 19 + TanStack Router + SSR 水合
  routes-BxCyNfCC.js     334 B   唯一的 route：渲染 <iframe src="/christmas.html">
  styles-CsvW-_jh.css     20 KB  外壳样式（iframe 铺满全屏）
__grok/                  PWA manifest + 180px 图标
favicon.svg  og.jpg      站点图标与分享图
extras/                  从 christmas.html 里解码出来的素材（便于复用）
  font-GreatVibes.ttf    354 KB  Google 的 Great Vibes 手写体（OFL 协议，已随文件附带）
  img-1.webp             342 KB  横向雪夜森林背景 1672×941
  img-2.webp             171 KB  竖屏背景 862×1824
```

## christmas.html 是什么

整站唯一的真东西。**没用任何框架、没 webgl、没打包器**——一只 `<canvas>` + Canvas2D，配上手写的 WebAudio 合成器，代码未压缩、带中文注释，1167 行。

场景构成：

| 模块 | 位置 | 做法 |
|---|---|---|
| 背景 | CSS `background-image` | 内联 webp 照片 + 视差层 `.night` / `.veil`，用 `aspect-ratio` 媒体查询切换横竖两版 |
| 树 | `leaves()` / `sprout()` / `firSpray()` | 程序化生成松针：4 组明暗 × 4 种姿态的枝条 sprite 重复贴，圆柱半径 `radiusAt` 定义树冠锥形 |
| 彩灯球 | `bauble()` / `glass` / `metal` | 每个球用径向渐变 + 环境反光高光做玻璃感，金帽是独立金属渐变 |
| 树顶星 | `makeStar()` / `topper()` | 五角星 + 512px 光芒 sprite 叠加 |
| 金丝 | `wire()` / `trail()` | 两道绕树螺旋线，按 z 分前后两次绘制 |
| 礼盒 | `makeGifts()` | 正交投影手绘，盒面/盒盖/缎带分层，一次性渲染到离屏 canvas 复用 |
| 雪 / 地面 | `snowfall()` / `ground()` | 雪花粒子 + 158 个地面反光点，按秒计算、与帧率解耦 |
| 烟花 | `burst()` / `drawBursts()` | 「惊喜」按钮触发，远景升空 + 近景星屑 |
| 音乐 | `music` IIFE | **纯合成**《铃儿响叮当》副歌：oscillator + 自定义衰减包络 + 生成的卷积混响 IR |
| 交互 | `spin`/`snow`/`drag`/`reflect()` | 拖拽旋转、旋转/灯光/飘雪/惊喜四键、`prefers-reduced-motion` 自适应、全屏 API |

几个值得抄的点：

- `softDisk()` 先渲染到 128px 离屏 canvas 再 `drawImage` 放大 —— 比每帧 `createRadialGradient` 快一个数量级，全站的光晕/雪点/星光都吃这个。
- 所有动画用 `dt` 秒推进（`frame(now)` 里算 delta），不写死帧数，120Hz 屏和 60Hz 屏观感一致。
- `resolution()` 动态降采样：连续测量帧时，掉帧就降 canvas 分辨率。
- 全部资源内联成 base64，换来的就是单文件可离线分发的圣诞卡片。

## 版权

页面本身是原作者（@DongQingAsk）用 Grok 生成的个人作品，字体 Great Vibes 为 SIL OFL 1.1（许可全文已内联在 `christmas.html` 末尾）。学习/自用可，公开发布建议注明出处。