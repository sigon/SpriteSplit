#!/usr/bin/env python3
"""
PicSplit CLI — 图片去背景 + 裁剪导出

用法:
    # 整张图去背景
    python picsplit.py input.png -o output/

    # 指定选区（图片坐标，空格分隔多个: x,y,w,h x,y,w,h ...）
    python picsplit.py input.png -o output/ -s 0,0,64,64 128,0,64,64

    # 导出时缩放到指定尺寸
    python picsplit.py input.png -o output/ --size 32x32

    # 调整去背景阈值 (0~1，默认 0.5)
    python picsplit.py input.png -o output/ --threshold 0.3

依赖: pip install rembg pillow
"""

import argparse
import sys
from pathlib import Path
from io import BytesIO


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


def remove_bg(image_bytes: bytes, threshold: float = 0.5) -> bytes:
    """使用 rembg 去背景，返回透明 PNG 的 bytes"""
    from rembg import remove, new_session
    session = new_session("u2netp")
    return remove(image_bytes, session=session, alpha_matting=True,
                  alpha_matting_foreground_threshold=threshold)


def process_image(input_path: Path, output_dir: Path, selections: list,
                  output_size: tuple[int, int] | None,
                  threshold: float, base_name: str | None):
    from PIL import Image

    # 读取原图
    with open(input_path, "rb") as f:
        raw = f.read()

    # 去背景
    print(f"  去背景中 (rembg/u2net)...")
    bg_removed = remove_bg(raw, threshold)
    img = Image.open(BytesIO(bg_removed)).convert("RGBA")

    output_dir.mkdir(parents=True, exist_ok=True)
    name = base_name or input_path.stem

    if not selections:
        # 整图导出
        out_name = f"{name}.png"
        if output_size:
            img = img.resize(output_size, Image.LANCZOS)
        out_path = output_dir / out_name
        img.save(out_path, "PNG")
        print(f"  → {out_path}")
        return

    # 裁剪选区
    for i, (x, y, w, h) in enumerate(selections):
        cropped = img.crop((x, y, x + w, y + h))
        if output_size:
            cropped = cropped.resize(output_size, Image.LANCZOS)
        out_path = output_dir / f"{name}_{i + 1:03d}.png"
        cropped.save(out_path, "PNG")
        print(f"  → {out_path}")


def main():
    parser = argparse.ArgumentParser(
        description="PicSplit CLI — 图片去背景 + 裁剪导出",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
示例:
  python picsplit.py monster.png -o out/
  python picsplit.py sheet.png -o out/ -s 0,0,64,64 64,0,64,64 --size 32x32
  python picsplit.py photo.jpg -o out/ --threshold 0.7
        """,
    )
    parser.add_argument("input", type=Path, help="输入图片路径")
    parser.add_argument("-o", "--output", type=Path, required=True, help="输出目录")
    parser.add_argument("-s", "--selections", nargs="*", type=parse_rect, help="选区列表: x,y,w,h x,y,w,h ...")
    parser.add_argument("--size", type=parse_size, help="输出尺寸: WxH")
    parser.add_argument("-t", "--threshold", type=float, default=0.5, help="去背景阈值 0~1 (默认 0.5)")
    parser.add_argument("-n", "--name", type=str, help="输出文件名前缀 (默认用输入文件名)")
    args = parser.parse_args()

    if not args.input.exists():
        print(f"错误: 文件不存在 — {args.input}", file=sys.stderr)
        sys.exit(1)

    process_image(
        input_path=args.input,
        output_dir=args.output,
        selections=args.selections or [],
        output_size=args.size,
        threshold=args.threshold,
        base_name=args.name,
    )
    print("完成。")


if __name__ == "__main__":
    main()
