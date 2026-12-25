"""需求编号：未提供【主角独立帧脚底对齐】
功能：只平移原图，输出对齐帧和逐帧检查报告。
@author liusai
"""

import json
import sys
from pathlib import Path
from statistics import mean

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
ANIMATIONS = ROOT / "UI/Assets/Characters/Player/Animations"
OUTPUT = ANIMATIONS / "Aligned"
REPORT = ROOT / ".godot/body_align_report.json"
COUNTS = {"idle": 4, "walk": 12, "attack": 5, "hit": 3, "death": 6}
SIZE = 512
MIN_ALPHA = 16


def measure(image):
    """1. 找可见范围。2. 计算脚底、中心和贴边情况。"""
    # 步骤1：忽略透明度低于 16 的像素。
    bbox = image.getchannel("A").point(lambda a: 255 if a >= MIN_ALPHA else 0).getbbox()
    if not bbox:
        raise ValueError("帧内没有可见像素")

    # 步骤2：PIL 的右边和下边不包含在范围内。
    x1, y1, x2, y2 = bbox
    return {
        "bbox": bbox,
        "foot_y": y2 - 1,
        "cx": (x1 + x2) / 2,
        "touching_edge": x1 <= 0 or y1 <= 0 or x2 >= SIZE or y2 >= SIZE,
    }


def align_frame(source, destination, target_cx, target_foot_y):
    """1. 计算整数位移。2. 留出边距。3. 平移并检查输出。"""
    with Image.open(source) as image:
        if image.size != (SIZE, SIZE) or image.mode != "RGBA":
            raise ValueError(f"{source} 必须是 512x512 RGBA")

        # 步骤1：倒地帧也按可见下沿对齐。
        original = measure(image)
        want_x = round(target_cx - original["cx"])
        want_y = round(target_foot_y - original["foot_y"])

        # 步骤2：连极淡的像素也保留，四边各留一像素。
        x1, y1, x2, y2 = image.getchannel("A").getbbox()
        if x2 - x1 > SIZE - 2 or y2 - y1 > SIZE - 2:
            raise ValueError(f"{source} 无法在不裁切的情况下避免贴边")
        dx = max(1 - x1, min(want_x, SIZE - 1 - x2))
        dy = max(1 - y1, min(want_y, SIZE - 1 - y2))

        # 步骤3：直接复制 RGBA，避免再次混合透明度。
        result = Image.new("RGBA", image.size)
        result.paste(image, (dx, dy))
        aligned = measure(result)
        result.save(destination)
        return {
            "source": source.relative_to(ANIMATIONS).as_posix(),
            "output": destination.relative_to(ANIMATIONS).as_posix(),
            "original": original,
            "aligned": aligned,
            "dx": dx,
            "dy": dy,
            "clamped": (dx, dy) != (want_x, want_y),
        }


def main():
    """1. 核对原帧。2. 求待机基准。3. 对齐并统计。4. 写报告并检查贴边。"""
    # 步骤1：按原文件编号检查，避免少帧或错序。
    sources = {}
    for action, count in COUNTS.items():
        folder = ANIMATIONS / f"{action.title()}_Body"
        sources[action] = [folder / f"{action}_body_{i:02}.png" for i in range(1, count + 1)]
        if sorted(folder.glob("*.png")) != sources[action]:
            raise ValueError(f"{folder} 应有连续编号的 {count} 帧")

    # 步骤2：保留待机中心的半像素精度。
    idle = []
    for source in sources["idle"]:
        with Image.open(source) as image:
            idle.append(measure(image))
    target_cx = mean(frame["cx"] for frame in idle)
    target_foot_y = mean(frame["foot_y"] for frame in idle)
    print(f"target_foot_y={target_foot_y} target_cx={target_cx}")

    # 步骤3：按动作统计对齐前后的脚底极差。
    OUTPUT.mkdir(exist_ok=True)
    frames = []
    for action, paths in sources.items():
        group = []
        for index, source in enumerate(paths, 1):
            destination = OUTPUT / f"{action}_{index:02}.png"
            group.append(align_frame(source, destination, target_cx, target_foot_y))
        frames.extend(group)
        before = [frame["original"]["foot_y"] for frame in group]
        after = [frame["aligned"]["foot_y"] for frame in group]
        print(f"{action} ({len(group)}): foot_y range {max(before)-min(before)} -> {max(after)-min(after)}")

    # 步骤4：先保存报告，再列出贴边帧并报错。
    report = {
        "min_alpha": MIN_ALPHA,
        "target_cx": target_cx,
        "target_foot_y": target_foot_y,
        "death_rule": "全部倒地帧与待机帧对齐脚底和水平中心，必要时夹紧。",
        "frames": frames,
    }
    REPORT.parent.mkdir(exist_ok=True)
    REPORT.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    edges = [frame["output"] for frame in frames if frame["aligned"]["touching_edge"]]
    print(f"frames={len(frames)} clamped={sum(f['clamped'] for f in frames)} touching_edge={len(edges)}")
    if edges:
        raise ValueError(f"输出贴边或越界：{edges}")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        sys.exit(1)
