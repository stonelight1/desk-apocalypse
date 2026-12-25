"""需求编号：未提供【主角分层动画】
功能：从待机原图拆出八个关节贴图，生成装配数据和检查图。
@author liusai
"""
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
PLAYER = ROOT / "UI/Assets/Characters/Player"
PARTS = PLAYER / "Parts"
SHOTS = ROOT / ".godot/player_rig_shots"
SOURCE = PLAYER / "Animations/Idle_Body/idle_body_01.png"
# 原图左上角为 (0,0)，按从后到前的次序记录轴心。
PIVOTS = {
    "scarf_tail": (298, 261), "backpack": (295, 291),
    "arm_back": (208, 294), "leg_back": (218, 354),
    "leg_front": (262, 354), "torso": (240, 351),
    "arm_front": (274, 294), "head": (240, 258),
}
# 沿黑色描边的外沿落点。越过透明区的线只用来闭合选区。
CUTS = {
    "head": [(0,0),(511,0),(511,249),(319,249),(318,252),(308,252),
             (300,251),(298,254),(289,259),(285,254),(277,252),(271,257),
             (261,265),(251,268),(252,257),(239,263),(228,266),(204,266),
             (193,268),(176,271),(0,271)],
    "scarf_tail": [(297,252),(310,249),(410,249),(410,316),(361,312),
                   (344,297),(341,281),(335,270),(326,263),(318,259),(297,256)],
    "arm_front": [(252,298),(255,286),(261,279),(271,274),(280,273),(288,278),
                  (291,286),(291,290),(299,300),(300,310),(296,314),(298,327),
                  (302,330),(302,347),(304,351),(303,362),(295,370),(289,371),(287,371),
                  (286,370),(267,370),(264,369),(263,368),(263,366),(261,364),(260,363),
                  (258,361),(258,351),(263,343),(263,332),(266,326),
                  (266,323),(260,322),(255,314)],
    "backpack": [(289,257),(299,250),(331,249),(392,270),(397,378),(303,378),
                 (294,365),(284,313),(289,282),(297,280),(297,272),(291,265)],
    "arm_back": [(160,286),(200,286),(206,292),(205,308),(203,318),(200,323),
                 (200,335),(198,342),(192,352),(191,358),(198,362),(197,368),(158,368)],
    "leg_back": [(157,364),(201,363),(205,363),(209,364),(231,365),(236,369),(245,376),
                 (245,460),(157,460)],
    "leg_front": [(245,372),(249,365),(255,365),(256,364),(261,364),(282,362),(300,366),(330,385),
                  (330,460),(245,460)],
}


def contact_hull(image, pivot):
    """1. 取可见轮廓的端点。2. 只保留旋转时可能落地的外沿顶点。"""
    # 步骤1：取每行两端，忽略几乎透明的散点。
    alpha = image.getchannel("A").point(lambda a: 255 if a >= 128 else 0)
    points = set()
    for y in range(image.height):
        box = alpha.crop((0, y, image.width, y + 1)).getbbox()
        if box:
            for x in (box[0], box[2]):
                for edge in (y, y + 1):
                    points.add((x - pivot[0], edge - pivot[1]))

    # 步骤2：用单调链算法去掉内侧顶点。
    hull = []
    for reverse in (False, True):
        side = []
        for x, y in sorted(points, reverse=reverse):
            while len(side) >= 2:
                (a, b), (c, d) = side[-2:]
                if (c-a)*(y-b) > (d-b)*(x-a):
                    break
                side.pop()
            side.append((x, y))
        hull.extend(side[:-1])
    return hull


def underpaint(layers, source):
    """1. 补齐手套下方的腿和后臂。2. 补齐衣物被头、手臂遮挡的部分。"""
    # 步骤1：只在下层补色，保留上层描边。
    fills = {
        "leg_back": [([(200,370),(200,355),(206,349),(223,348),(232,354),(233,370)], "#f6b997")],
        "leg_front": [([(250,368),(245,355),(250,347),(265,344),(276,349),
                        (289,371),(288,375),(262,377)], "#fac4a5")],
        "arm_back": [([(194,313),(207,313),(201,334),(190,329)], "#d7a688"),
                     ([(197,288),(208,287),(214,293),(214,306),(204,321),(197,315)], "#b19077"),
                     ([(187,322),(203,328),(201,340),(196,348),(186,347)], "#534340"),
                     ([(193,341),(199,345),(201,351),(199,360),(194,364),(186,351)], "#473835")],
        "scarf_tail": [([(290,258),(302,251),(325,260),(337,279),(309,269)], "#842326")],
        "backpack": [([(281,268),(301,257),(315,286),(318,360),(304,360),(292,357),
                       (282,351),(276,344),(276,316)], "#53463f")],
        # 步骤2：补领口、肩窝、腰带和裤脚。
        "torso": [([(204,279),(206,254),(275,248),(286,261),(258,274)], "#95292a"),
                  ([(250,289),(276,275),(286,289),(283,312),(280,328),(250,324)], "#744b36"),
                  ([(251,288),(266,284),(265,306),(270,325),(250,324)], "#aa7e5a"),
                  ([(249,322),(280,322),(281,343),(252,344)], "#664132"),
                  ([(248,338),(279,339),(283,352),(280,359),(273,362),(251,365)], "#52473e")],
    }
    for name, patches in fills.items():
        base = Image.new("RGBA", layers[name].size)
        draw = ImageDraw.Draw(base)
        for polygon, color in patches:
            draw.polygon(polygon, fill=color, outline="#130e0d", width=2)
        if name == "torso":
            draw.line([(254,354),(269,350),(276,345)], "#423930", 2)
            draw.line([(254,355),(269,351),(276,346)], "#706152", 1)
            draw.rounded_rectangle((265,321,274,341), 3, "#714b38", "#261914", 2)
            draw.line([(268,324),(268,336)], "#966044", 2)
        elif name == "backpack":
            draw.polygon([(283,299),(296,321),(301,350),(290,351),(281,345)], "#423735")
        elif name == "arm_back":
            draw.ellipse((189,343,201,358), "#4f3f3a", "#140f0f", 2)
        # 原图内部大多是 253，避开外沿和已有像素。
        mask = source.getchannel("A").point(lambda a: 255 if a >= 245 else 0)
        occupied = layers[name].getchannel("A").point(lambda a: 255 if a else 0)
        base.putalpha(ImageChops.multiply(base.getchannel("A"), ImageChops.subtract(mask, occupied)))
        combined = Image.alpha_composite(base, layers[name])
        # 在补色边缘内外各一像素过渡，不处理脸或原图外沿。
        patch = base.getchannel("A")
        edge = ImageChops.subtract(patch.filter(ImageFilter.MaxFilter(3)),
                                   patch.filter(ImageFilter.MinFilter(3)))
        blurred = combined.filter(ImageFilter.GaussianBlur(0.85))
        blurred.putalpha(combined.getchannel("A"))
        layers[name] = Image.composite(blurred, combined, edge)


def split(source):
    """1. 按描边划分原图。2. 补关节并检查头部像素。"""
    # 步骤1：每个原始像素只归一个部件。
    left = Image.new("L", source.size, 255)
    layers = {}
    for name, polygon in CUTS.items():
        mask = Image.new("L", source.size)
        ImageDraw.Draw(mask).polygon(polygon, fill=255)
        layers[name] = Image.new("RGBA", source.size)
        layers[name].paste(source, mask=ImageChops.darker(left, mask))
        left = ImageChops.subtract(left, mask)
    layers["torso"] = Image.new("RGBA", source.size)
    layers["torso"].paste(source, mask=left)
    # 去掉躯干选区外散落的透明噪点，头部保留原图全部像素。
    torso = layers["torso"]
    torso.putalpha(torso.getchannel("A").point(lambda a: a if a > 1 else 0))
    # 步骤2：检查头部所有非透明像素的四个通道。
    underpaint(layers, source)
    head = layers["head"]
    for pixel, original in zip(head.get_flattened_data(), source.get_flattened_data()):
        if pixel[3]:
            assert pixel == original
    return layers


def export(source, layers):
    """1. 裁剪贴图并记录轴心。2. 按层级重组并输出对比图。"""
    # 步骤1：以原图为坐标系，记录裁剪框和轴心。
    meta = {}
    sheet = Image.new("RGB", (1280, 640), "#252223")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype("C:/Windows/Fonts/msyhbd.ttc", 18)
    rebuilt = Image.new("RGBA", source.size)
    for index, (name, pivot) in enumerate(PIVOTS.items()):
        layer = layers[name]
        box = layer.getbbox()
        crop = layer.crop(box)
        crop.save(PARTS / (name + ".png"))
        meta[name] = dict(bbox=box, pivot=pivot, z_index=10*(index+1),
                          hull=contact_hull(layer, pivot))
        rebuilt.alpha_composite(crop, box[:2])
        x, y = index % 4 * 320, index // 4 * 320
        draw.rounded_rectangle((x+6,y+6,x+313,y+313), 12, "#3a3535")
        draw.text((x+18,y+15), f"{name}   {pivot}", "#ffdb91", font)
        scale = min(282/crop.width, 245/crop.height, 3)
        thumb = crop.resize((round(scale*crop.width), round(scale*crop.height)))
        pos = (x+160-thumb.width//2, y+175-thumb.height//2)
        sheet.paste(thumb, pos, thumb)
        u = pos[0] + (pivot[0]-box[0])*scale
        v = pos[1] + (pivot[1]-box[1])*scale
        draw.ellipse((u-5,v-5,u+5,v+5), "#ffda75", "#251a10", 2)
        print(name, box, pivot, meta[name]["z_index"])
    meta["arm_front"]["grip"] = [280, 353]
    (PARTS / "parts_meta.json").write_text(json.dumps(meta, indent=2), encoding="utf8")
    sheet.save(SHOTS / "parts_sheet.png")
    # 步骤2：并排展示原图和使用实际裁剪位置的重组图。
    # 原图半透明的关节叠加补色后，检查是否有越界或遗漏。
    assert ImageChops.difference(source, rebuilt).getchannel("A").getextrema()[1] <= 10
    compare = Image.new("RGB", (800, 450), "#393434")
    for i, (title, image) in enumerate([("待机原图", source), ("分层重组", rebuilt)]):
        ImageDraw.Draw(compare).text((200+400*i,26), title, "#ffdb91", font, anchor="mm")
        compare.paste(image, (400*i-56,-6), image)
    compare.save(SHOTS / "reassembled_vs_orig.png")


if __name__ == "__main__":
    PARTS.mkdir(parents=True, exist_ok=True)
    SHOTS.mkdir(parents=True, exist_ok=True)
    original = Image.open(SOURCE)
    export(original, split(original))
