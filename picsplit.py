#!/usr/bin/env python3
"""
PicSplit CLI — 图片去背景 + 裁剪导出

用法:
    # AI 模型去背景
    python picsplit.py input.png -o output/ -m isnet

    # 色键泛洪去背景 (适合纯色背景的 sprite sheet)
    python picsplit.py input.png -o output/ --color-key

    # 选区裁剪 + 统一缩放
    python picsplit.py input.png -o output/ -s 0,0,64,64 --size 32x32

模型: u2netp(快,5MB) / u2net(准,176MB) / isnet(最准,176MB)
"""

import argparse
import sys
from pathlib import Path
from io import BytesIO
from collections import deque


# ── argparse helpers ────────────────────────────────────────────

def parse_rect(s: str) -> tuple[int, int, int, int]:
    parts = s.split(",")
    if len(parts) != 4:
        raise ValueError(f"选区格式应为 x,y,w,h: {s}")
    return int(parts[0]), int(parts[1]), int(parts[2]), int(parts[3])


def parse_size(s: str) -> tuple[int, int]:
    parts = s.split("x")
    if len(parts) != 2:
        raise ValueError(f"尺寸格式应为 WxH: {s}")
    return int(parts[0]), int(parts[1])


# ── AI 模型去背景 ──────────────────────────────────────────────

def remove_bg_ai(image_bytes: bytes, model: str, threshold: float) -> bytes:
    from rembg import remove, new_session
    session = new_session(model)
    return remove(image_bytes, session=session, alpha_matting=True,
                  alpha_matting_foreground_threshold=threshold)


# ── 色键泛洪去背景 ─────────────────────────────────────────────

def remove_bg_floodfill(image_bytes: bytes, tolerance: float = 0.15,
                        sample_edges: bool = True) -> bytes:
    """从图片边缘泛洪，去除连通背景色"""
    from PIL import Image
    import numpy as np

    img = Image.open(BytesIO(image_bytes)).convert("RGBA")
    arr = np.array(img).astype(np.int32)
    h, w = arr.shape[:2]

    # 自动检测背景色：边缘像素中位数
    if sample_edges:
        edge_pixels = np.concatenate([
            arr[0, :, :3], arr[-1, :, :3],
            arr[1:-1, 0, :3], arr[1:-1, -1, :3]
        ], axis=0)
        bg = np.median(edge_pixels, axis=0).astype(np.int32)
    else:
        # 默认白色背景
        bg = np.array([255, 255, 255], dtype=np.int32)

    th = int(tolerance * 255)
    # visited: 0=未访问, 1=背景, 2=前景
    visited = np.zeros((h, w), dtype=np.uint8)

    def is_bg(x: int, y: int) -> bool:
        px = arr[y, x, :3].astype(np.int32)
        return np.max(np.abs(px - bg)) < th

    # BFS 从四边开始
    q = deque()
    for x in range(w):
        for y in [0, h - 1]:
            if visited[y, x] == 0:
                if is_bg(x, y):
                    visited[y, x] = 1; q.append((x, y))
                else:
                    visited[y, x] = 2
    for y in range(1, h - 1):
        for x in [0, w - 1]:
            if visited[y, x] == 0:
                if is_bg(x, y):
                    visited[y, x] = 1; q.append((x, y))
                else:
                    visited[y, x] = 2

    dirs = [(0, 1), (0, -1), (1, 0), (-1, 0)]
    while q:
        cx, cy = q.popleft()
        for dx, dy in dirs:
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < w and 0 <= ny < h and visited[ny, nx] == 0:
                if is_bg(nx, ny):
                    visited[ny, nx] = 1; q.append((nx, ny))
                else:
                    visited[ny, nx] = 2

    # 背景 → 透明，前景保留
    bg_mask = visited == 1
    arr[bg_mask, 3] = 0  # alpha = 0
    arr[bg_mask, :3] = 0  # RGB = 0

    out = Image.fromarray(arr.astype(np.uint8), "RGBA")

    buf = BytesIO()
    out.save(buf, format="PNG")
    return buf.getvalue()


# ── 主流程 ──────────────────────────────────────────────────────

def process(input_path: Path, output_dir: Path, selections: list,
            output_size: tuple[int, int] | None,
            model: str | None, threshold: float, base_name: str | None,
            color_key: bool, tolerance: float):
    from PIL import Image

    with open(input_path, "rb") as f:
        raw = f.read()

    if color_key:
        print(f"  去背景中 (边缘泛洪, tolerance={tolerance})...")
        raw = remove_bg_floodfill(raw, tolerance)
    elif model:
        print(f"  去背景中 (rembg/{model})...")
        raw = remove_bg_ai(raw, model, threshold)
    else:
        print("  跳过去背景")

    img = Image.open(BytesIO(raw)).convert("RGBA")
    output_dir.mkdir(parents=True, exist_ok=True)
    name = base_name or input_path.stem

    if not selections:
        out_name = f"{name}.png"
        if output_size:
            img = img.resize(output_size, Image.LANCZOS)
        out_path = output_dir / out_name
        img.save(out_path, "PNG")
        print(f"  → {out_path}")
        return

    for i, (x, y, w, h) in enumerate(selections):
        cropped = img.crop((x, y, x + w, y + h))
        if output_size:
            cropped = cropped.resize(output_size, Image.LANCZOS)
        out_path = output_dir / f"{name}_{i + 1:03d}.png"
        cropped.save(out_path, "PNG")
        print(f"  → {out_path}")


def main():
    parser = argparse.ArgumentParser(
        description="PicSplit CLI",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
示例:
  python picsplit.py img.png -o out/ -m isnet
  python picsplit.py img.png -o out/ --color-key -t 0.15
  python picsplit.py img.png -o out/ -s 0,0,64,64 --size 32x32
        """,
    )
    parser.add_argument("input", type=Path, help="输入图片路径")
    parser.add_argument("-o", "--output", type=Path, required=True, help="输出目录")
    parser.add_argument("-s", "--selections", nargs="*", type=parse_rect, help="选区: x,y,w,h")
    parser.add_argument("--size", type=parse_size, help="输出尺寸: WxH")
    parser.add_argument("-m", "--model", choices=["u2netp", "u2net", "isnet"],
                        help="AI 去背景模型")
    parser.add_argument("--threshold", type=float, default=0.5)
    parser.add_argument("--color-key", action="store_true", help="色键泛洪去背景")
    parser.add_argument("-t", "--tolerance", type=float, default=0.15,
                        help="泛洪容差 0~1 (默认 0.15)")
    parser.add_argument("-n", "--name", type=str, help="输出文件名前缀")
    args = parser.parse_args()

    if not args.input.exists():
        print(f"错误: 文件不存在 — {args.input}", file=sys.stderr)
        sys.exit(1)

    process(
        input_path=args.input,
        output_dir=args.output,
        selections=args.selections or [],
        output_size=args.size,
        model=args.model,
        threshold=args.threshold,
        base_name=args.name,
        color_key=args.color_key,
        tolerance=args.tolerance,
    )
    print("完成。")


if __name__ == "__main__":
    main()
