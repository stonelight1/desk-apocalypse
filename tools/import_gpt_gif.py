"""需求编号：未提供【GPT 动图一键导入】
功能：把 GIF/WebP 拆成脚底对齐的透明 PNG，可选深灰底预览。
@author liusai
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageSequence


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--src", required=True, type=Path, help="输入 GIF 或 WebP")
    parser.add_argument("--out-dir", required=True, type=Path, help="PNG 输出目录")
    parser.add_argument("--prefix", default="frame", help="文件名前缀，默认 frame")
    parser.add_argument("--canvas", default="680x512", help="画布宽x高，默认 680x512")
    parser.add_argument("--foot-y", type=int, default=464, help="鞋底所在行，从 0 开始")
    parser.add_argument("--align", choices=("boot", "body"), default="boot",
                        help="水平居中依据，boot 用鞋部，body 用全身")
    parser.add_argument("--ref-height", type=int, help="首帧可见高度，所有帧用相同比例")
    parser.add_argument("--bg-tol", type=int, help="去白底容差 0~255，默认不去底")
    parser.add_argument("--preview-gif", type=Path, help="深灰底预览 GIF 路径")
    args = parser.parse_args()
    try:
        width, height = map(int, args.canvas.lower().split("x"))
    except ValueError:
        parser.error("--canvas 格式应为 680x512")
    args.canvas = (width, height)
    if min(args.canvas) <= 0 or (args.ref_height is not None and args.ref_height <= 0):
        parser.error("画布尺寸和参考高度必须大于 0")
    if args.bg_tol is not None and not 0 <= args.bg_tol <= 255:
        parser.error("--bg-tol 应在 0~255 之间")
    if Path(args.prefix).name != args.prefix:
        parser.error("--prefix 只填写文件名前缀")
    if args.preview_gif and (args.preview_gif.suffix.lower() != ".gif"
                             or args.preview_gif.resolve() == args.src.resolve()):
        parser.error("--preview-gif 需指定与原图不同的 GIF 路径")
    return args


def remove_white(frame, tolerance):
    """1. 检查透明度和四角颜色。2. 只去掉连到四角的白底。"""
    # 步骤1：原帧有透明像素时保留原透明度。
    r, g, b, alpha = frame.split()
    if alpha.getextrema()[0] < 255:
        return
    w, h = frame.size
    corners = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
    white = ImageChops.darker(ImageChops.darker(r, g), b).point(
        lambda value: 255 if value >= 255 - tolerance else 0)
    if not all(white.getpixel(point) for point in corners):
        return

    # 步骤2：标记连通白底，保留轮廓内的白色。
    for point in corners:
        if white.getpixel(point) == 255:
            ImageDraw.floodfill(white, point, 128)
    frame.putalpha(white.point(lambda value: 0 if value == 128 else 255))


def align_frame(sprite, args, scale, index):
    """1. 等比缩放。2. 对齐鞋底和水平中心。3. 贴图前后检查四边。"""
    # 步骤1：所有帧沿用首帧比例，保留动作起伏。
    w = max(1, round(sprite.width * scale))
    h = max(1, round(sprite.height * scale))
    if w > args.canvas[0] - 2 or h > args.canvas[1] - 2:
        raise ValueError(f"第 {index} 帧 {w}x{h} 放不下，贴边或越界")
    if (w, h) != sprite.size:
        sprite = sprite.resize((w, h), Image.Resampling.LANCZOS)

    # 步骤2：鞋部取底部 15%，全身取完整可见范围。
    alpha = sprite.getchannel("A")
    bounds = alpha.getbbox()
    if not bounds:
        raise ValueError(f"第 {index} 帧缩放后完全透明")
    left, top, right, bottom = bounds
    if args.align == "boot":
        shoe_top = bottom - max(1, round((bottom - top) * 0.15))
        left, _, right, _ = alpha.crop((0, shoe_top, w, bottom)).getbbox()
    dx = round((args.canvas[0] - left - right) / 2)
    dy = args.foot_y - (bottom - 1)
    print(f"{index:02d} dx={dx} dy={dy} new_h={bottom - top} foot_y={bottom - 1 + dy}")

    # 步骤3：先查未裁切范围，再核对输出透明通道。
    expected = (bounds[0] + dx, top + dy, bounds[2] + dx, bottom + dy)
    if (min(expected[:2]) <= 0 or expected[2] >= args.canvas[0]
            or expected[3] >= args.canvas[1]):
        raise ValueError(f"第 {index} 帧贴边或越界，bbox={expected} canvas={args.canvas}")
    result = Image.new("RGBA", args.canvas)
    result.paste(sprite, (dx, dy))
    if result.getchannel("A").getbbox() != expected:
        raise ValueError(f"第 {index} 帧输出可见范围与预期不符")
    return result


def main():
    """1. 逐帧解码并去白底。2. 对齐并保存 PNG。3. 按原帧时长生成预览。"""
    args = parse_args()
    previews, durations = [], []
    with Image.open(args.src, formats=("GIF", "WEBP")) as source:
        args.out_dir.mkdir(parents=True, exist_ok=True)
        for index, raw in enumerate(ImageSequence.Iterator(source), 1):
            # 步骤1：先还原完整画面，再按需去白底。
            frame = raw.convert("RGBA")
            if args.bg_tol is not None:
                remove_white(frame, args.bg_tol)
            bbox = frame.getchannel("A").getbbox()
            if not bbox:
                raise ValueError(f"第 {index} 帧完全透明")
            sprite = frame.crop(bbox)

            # 步骤2：用首帧确定比例，按原顺序编号。
            if index == 1:
                scale = args.ref_height / sprite.height if args.ref_height else 1.0
            result = align_frame(sprite, args, scale, index)
            result.save(args.out_dir / f"{args.prefix}_{index:02d}.png")
            if args.preview_gif:
                preview = Image.new("RGB", result.size, "#303034")
                preview.paste(result, mask=result.getchannel("A"))
                previews.append(preview)
                durations.append(raw.info.get("duration", 100))

    # 步骤3：预览单独铺底，PNG 保留透明度。
    if args.preview_gif:
        args.preview_gif.parent.mkdir(parents=True, exist_ok=True)
        previews[0].save(args.preview_gif, save_all=True, append_images=previews[1:],
                         duration=durations, loop=0)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        print(f"导入失败：{error}", file=sys.stderr)
        sys.exit(1)
