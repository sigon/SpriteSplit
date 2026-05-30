# SpriteSplit

> [English](README.md)

Mac 原生精灵图裁剪工具。从 AI 生成的图片或 sprite sheet 中快速框选、去背景、批量导出为统一尺寸的 PNG。

## 功能

- 拖拽或菜单打开任意图片格式（PNG/JPEG/WebP/TIFF/BMP/HEIC）
- 鼠标框选矩形区域，自动吸附网格（16/32/64 可切换）
- 支持多个选区，每个独立命名
- 点击选中选区，拖拽移动，拉四角调整大小
- 边缘泛洪去背景 — 自动检测背景色，容差可调
- 每选区独立去背景开关 + 容差滑块
- 导出选区为 PNG，统一缩放到指定尺寸（16/32/64 或自定义）
- 项目文件保存/加载（.spritesplit 格式）

## 安装

macOS 14+ (Sonoma) 系统。

```bash
git clone https://github.com/sigon/SpriteSplit.git
cd SpriteSplit
./build-app.sh
open .build/app/SpriteSplit.app
```

或用 Xcode 打开 `Package.swift` 直接运行。

## 使用

1. **打开图片** — 拖拽图片到窗口，或 File → Open
2. **创建选区** — 在图片上拖拽鼠标创建正方形选区，自动吸附网格
3. **调整选区** — 点击选中，拖拽主体移动，拉角缩放
4. **去背景** — 每个选区可以开启去背景，调节容差至合适值
5. **命名** — 每个选区可自定义名称，导出时用作文件名
6. **导出** — 点击「导出全部」或 Cmd+E，选择输出目录和尺寸

## CLI 工具

也提供 Python 命令行版本，支持 rembg AI 模型去背景：

```bash
pip install rembg pillow numpy
python picsplit.py input.png -o output/ --color-key -t 0.15
python picsplit.py input.png -o output/ -m isnet -s 0,0,64,64 --size 32x32
```

## 技术栈

- SwiftUI + AppKit，macOS 14+
- 色键泛洪算法（BFS 边缘扩展 + 灰度 mask + CGImage.masking）
- NSBitmapImageRep 像素级颜色检测
- MVVM 架构 + @Observable 状态管理

## 许可证

MIT
