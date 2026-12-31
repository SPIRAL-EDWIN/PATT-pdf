<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="brand/logo-horizontal-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="brand/logo-horizontal-light.svg">
  <img alt="PATT-PDF 标志" src="brand/logo-horizontal-light.svg" width="300">
</picture>

### 翻译 PDF，版面不动。

PATT-PDF 把中文译文放回英文原来的位置，<br>
尽量让图片、表格、线条和数字留在原处。

[![Status: experimental](https://img.shields.io/badge/status-experimental-orange)](docs/STATUS.md)
[![Tests](https://github.com/SPIRAL-EDWIN/PATT-pdf/actions/workflows/tests.yml/badge.svg)](https://github.com/SPIRAL-EDWIN/PATT-pdf/actions/workflows/tests.yml)
[![Python: ≥3.10](https://img.shields.io/badge/python-%E2%89%A53.10-blue)](pyproject.toml)
[![Windows 11 x64](https://img.shields.io/badge/Windows_11_x64-PowerShell-blue)](docs/INSTALL.zh-CN.md#windows-11-x64)
[![macOS: Homebrew](https://img.shields.io/badge/macOS-Homebrew-orange?logo=homebrew&logoColor=white)](docs/INSTALL.zh-CN.md)
[![Linux](https://img.shields.io/badge/Linux-Debian%20%C2%B7%20Ubuntu-blue?logo=linux&logoColor=white)](docs/INSTALL.zh-CN.md)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-lightgrey)](LICENSE)

[English](README.md) · **简体中文**

[安装](#安装) · [使用](#使用) · [实际效果](#实际效果如何) · [目前的限制](#目前的限制) · [文档](#文档)

**新功能开发已暂停。** [当前实验版本](docs/STATUS.md)、安装脚本和测试仍可使用。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/showcase/hero-dark.jpg">
  <source media="(prefers-color-scheme: light)" srcset="docs/showcase/hero-light.jpg">
  <img src="docs/showcase/hero-light.jpg" alt="三张真实页面，每张沿对角线分为英文原文和 PATT-PDF 输出的简体中文" width="100%">
</picture>

<sub>真实页面，DeepL 翻译。每页沿对角线分为原文和 PATT-PDF 的输出。<br>
按 PATT 自己的检查，论文页和表格页通过；地图页未通过，因为图片里的文字保留了英文。<br>
地图页有九处短标注经过人工更正（<a href="#示例页面">说明、来源与许可</a>）。</sub>

</div>

## 安装

### Windows 11 x64

在任意 PowerShell 目录运行下面这一行。需要 x64 Python 3.10 或更高版本（已验证 3.12），无需 Git 或预先下载源码。

```powershell
powershell -NoProfile -Command "& ([scriptblock]::Create((irm https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.ps1)))"
```

Windows 安装器会检查字体和 OCR 环境。请另行准备中文排版所需的[四款 Noto CJK SC 字体](docs/INSTALL.zh-CN.md#windows-11-x64)。处理扫描件还需要 Tesseract 和英文识别数据。

### macOS 与 Linux

macOS 与 Linux，一行命令：

```bash
curl -fsSL https://raw.githubusercontent.com/SPIRAL-EDWIN/PATT-pdf/main/install.sh | bash
```

安装器分五步进行，每一步显示下载什么、大约多大以及进度。它装进自己的独立目录，最后自检。

- **在中国大陆下载快。** 默认通过清华 TUNA 镜像下载。安装器会先说明，并让你选择是否改用官方源（也可以直接加 `--mirror official`）。
- **改动系统前先询问。** Mac 上如果没有 Homebrew，会先征得你同意再安装。
- **已有的不重复装。** 已安装的字体不再下载；本机有 `uv` 就用它。

详细说明、手动安装与卸载见 [docs/INSTALL.zh-CN.md](docs/INSTALL.zh-CN.md)。

## 使用

在 Windows PowerShell 中[配置 DeepL 密钥](docs/INSTALL.zh-CN.md#准备字体并检查安装)后，可以先翻译前三页。

```powershell
& "$env:LOCALAPPDATA\PATT-PDF-App\patt-pdf.cmd" run ".\paper.pdf" --pages 1-3
```

macOS 和 Linux：

```bash
export DEEPL_AUTH_KEY=...            # 你自己的 DeepL API 密钥

patt-pdf run paper.pdf               # 先显示字符数，确认后才发送
patt-pdf run paper.pdf --pages 1-3   # 先试几页：7   7-9   7,9   1-3,7,10-
patt-pdf run ./papers --out ./zh --max-chars 20000 --yes      # 脚本用
```

译文 PDF 放在 `./translated`，终端里每个文件一行：

```text
pass    form.pdf    1 页                                          → translated/form.pdf
fail    paper.pdf   2 页：1 pass · 1 fail  数字或网址与原文不一致  → translated/paper.pdf
```

> **标为 `pass` 的页面也要复核。** 翻译服务可能把整段英文原样返回，自动检查仍可能通过。请对照原文查看有无漏译，并核对每笔金额对应的项目。`run` 也会保存已生成但检查失败的译本。单独运行 `publish` 时，默认只复制标为 `pass` 的文件。

`run` 会保留原始 PDF。除非指定 `--yes`，向 DeepL 发送待译文本前会先请你确认。使用 `--pages` 时，输出仍是整本文档，只有选中的页会被翻译。各步骤也可单独执行，详见[参考文档](docs/REFERENCE.md)中的 `report`、`compare` 和 `publish` 等命令。

## 你能得到什么

| | |
|---|---|
| **版面保留** | 文字在自己的框里替换。图片、图表、表格线和页码不重画，链接保留。 |
| **数字核对** | 检查从原文提取的数值能否在译文中找到。示例中，PATT 发现 DeepL 把应为 `620亿` 的 `62B` 译成了 `62亿`。 |
| **逐页报告** | 每页标为 `pass`、`review`、`unverified` 或 `fail`，报告会列出检查发现的问题。 |
| **预算由你定** | 先估算字符数，用 `--max-chars` 设定上限，再通过缓存减少重复请求。 |
| **可以离线** | 页面分析、版面测试和人工译文都不需要联网。OCR 在本机运行，只在需要的页面上调用。 |

## 实际效果如何？

7 份公开文档共 14 页，用 DeepL 翻译，按 PATT 自己的检查评定：

| 文档 | 页数 | 结果 | 未全部通过的原因 |
|---|:---:|---|---|
| 带图的论文 · arXiv 2201.11903 | 2 | 1 pass · 1 fail | DeepL 改了一个数字（`62B` → `62亿`） |
| 双栏论文，含表格和图表 · arXiv 2302.13971 | 3 | 2 review · 1 fail | 链接区域需核对；一处数字与原文不同 |
| 期刊文章 · PLOS ONE | 3 | 2 review · 1 fail | 链接区域需核对；一个脚注标记被重画 |
| 带示意图的标准文件 · NIST CSWP 29 | 2 | 1 review · 1 fail | 图片里的文字仍是英文 |
| 税务表格 · IRS W-9 | 1 | 1 pass | |
| 带地图和照片的科普单页 · USGS | 3 | 3 fail | 图片里的文字仍是英文 |

`fail` 表示检测到了问题，`pass` 仅表示自动检查没有发现问题。详见[报告示例](docs/sample/REPORT_SAMPLE.md)。

<sub>用 v0.4.0.dev0 在 Linux 上测得。在哪台机器上跑过什么、没跑过什么，见 [docs/STATUS.md](docs/STATUS.md)。</sub>

## 目前的限制

PATT-PDF 仍处于实验阶段。使用前请留意以下限制。

- **语言：**只支持英文 → 简体中文。
- **图片：**图片里的文字保留英文（报告里会列出）。
- **弯曲文字：**沿曲线排列的标注（如地图上的）保留英文。紧挨着它、没有位置可放的正体标注也保留英文。
- **术语：**不提供术语表时，短标注可能被误译（地图上的 "Faults" 曾被译成"故障"）。
- **样式：**段落内的斜体和链接颜色会丢失。
- **表格与公式：**表格按单元格原位翻译，但不重排；公式可能出错。
- **界面：**只有命令行。
- **平台** · [测试范围](docs/STATUS.md)覆盖 Windows 11 x64、Linux 和 macOS。Intel Mac 已在 CI 中测试。在全新 Mac 上安装 Homebrew 的流程和 Fedora、Arch、openSUSE 的软件包尚未验证。

## 隐私与费用

工作目录以明文保存原文和译文。DeepL 会收到待翻译文本，费用由 DeepL 决定。使用前请阅读 [DeepL、隐私与费用说明](docs/REFERENCE.md#deepl-key-cost-and-privacy)。

## 文档

[安装](docs/INSTALL.zh-CN.md) · [参考文档](docs/REFERENCE.md) · [状态与验证](docs/STATUS.md) · [更新记录](CHANGELOG.md) · [架构](docs/ARCHITECTURE.md) · [参与贡献](CONTRIBUTING.md) · [安全](SECURITY.md)

```bash
python -m pip install -e '.[dev]' && python -m pytest -q      # 开发
```

## 示例页面

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/showcase/more-dark.jpg">
  <source media="(prefers-color-scheme: light)" srcset="docs/showcase/more-light.jpg">
  <img src="docs/showcase/more-light.jpg" alt="另外三张真实页面，沿对角线分为原文与译文" width="100%">
</picture>

图片由 `tools/diagonal_compare.py` 根据下列文档生成；文档本身不在仓库中。

- Wei 等，*Chain-of-Thought Prompting Elicits Reasoning in Large Language Models*，[arXiv:2201.11903](https://arxiv.org/abs/2201.11903)，CC BY 4.0。
- Touvron 等，*LLaMA: Open and Efficient Foundation Language Models*，[arXiv:2302.13971](https://arxiv.org/abs/2302.13971)，CC BY 4.0。
- Coyle 等，[PLOS ONE 17(1): e0262897](https://doi.org/10.1371/journal.pone.0262897)，CC BY 4.0。
- 美国地质调查局 Fact Sheet 2016–3020、NIST CSWP 29、IRS W-9 表格：美国政府作品。

图片中的中文是机器翻译（DeepL），由本工具排入页面，属于对原作的修改，未经原作者认可。六页中有五页是翻译后的原样。地图页有九处短标注经过人工更正，相当于使用了术语表：图例标题 "Faults"（DeepL 译为"故障"，图中为"断层"）、断层名 Mission 和 Butano，以及六个分两行排的地名（如 San Francisco），早先的版本是逐行翻译它们的。另有六个图例条目，DeepL 当时是两两合并收到的，这里只做了拆分，没有改动它的用词。

## 许可证

[AGPL-3.0-or-later](LICENSE)。PATT-PDF 基于 PyMuPDF/MuPDF（AGPL 或商业许可）。依赖与字体见[第三方声明](THIRD_PARTY_NOTICES.md)。
