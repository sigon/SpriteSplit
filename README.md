# SpriteSplit

> [中文文档](README_cn.md)

A native macOS app for cropping sprite sheets and AI-generated images. Quickly draw selections, remove backgrounds, and batch export as uniformly-sized PNGs.

## Features

- Drag-and-drop or menu open any image format (PNG/JPEG/WebP/TIFF/BMP/HEIC)
- Draw rectangular selections with grid snapping (16/32/64 toggleable)
- Multiple selections per image, each independently named
- Click to select, drag to move, corner handles to resize
- Edge flood-fill background removal — auto-detects background color with adjustable tolerance
- Per-selection background removal toggle + tolerance slider
- Export selections as PNG, scaled to a unified output size (16/32/64 or custom)
- Project file save/load (.spritesplit format)

## Install

Requires macOS 14+ (Sonoma).

```bash
git clone https://github.com/sigon/SpriteSplit.git
cd SpriteSplit
./build-app.sh
open .build/app/SpriteSplit.app
```

Or open `Package.swift` directly in Xcode.

## Usage

1. **Open image** — drop an image onto the window, or File → Open
2. **Create selection** — drag on the image to draw a square selection (auto grid-snapped)
3. **Adjust selection** — click to select, drag to move, corner handles to resize
4. **Remove background** — enable per-selection, adjust tolerance slider to taste
5. **Name** — each selection has an editable name, used as the export filename
6. **Export** — click "Export All" or Cmd+E, choose output directory and size

## CLI Tool

A Python CLI version is also included, with rembg AI-powered background removal:

```bash
pip install rembg pillow numpy
python picsplit.py input.png -o output/ --color-key -t 0.15
python picsplit.py input.png -o output/ -m isnet -s 0,0,64,64 --size 32x32
```

## Tech Stack

- SwiftUI + AppKit, macOS 14+
- Color-key flood-fill algorithm (BFS edge expansion + grayscale mask + CGImage.masking)
- NSBitmapImageRep pixel-level color detection
- MVVM architecture with @Observable state management

## License

MIT
