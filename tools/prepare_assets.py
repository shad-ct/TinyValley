#!/usr/bin/env python3
"""
Prepares verified third-party assets (from ~/tinyvalley_raw) and original CC0 16x16
pixel art into res://assets/verified/, res://assets/market_32/, and res://assets/original/.
Never alters existing protected assets/chars/player.png.
"""
import os
import shutil
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
RAW = os.path.expanduser("~/tinyvalley_raw")
ASSETS = os.path.join(ROOT, "assets")
VERIFIED = os.path.join(ASSETS, "verified")
MARKET32 = os.path.join(ASSETS, "market_32")
ORIGINAL = os.path.join(ASSETS, "original")

os.makedirs(VERIFIED, exist_ok=True)
os.makedirs(MARKET32, exist_ok=True)
os.makedirs(ORIGINAL, exist_ok=True)

usage_rows = []


def copy_raw(src_rel, dst_rel, pack, scene_use, role):
    src = os.path.join(RAW, src_rel)
    dst = os.path.join(ASSETS, dst_rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    if os.path.exists(src):
        shutil.copy2(src, dst)
        usage_rows.append((pack, f"assets/{dst_rel}", scene_use, role, "OK"))
    else:
        print(f"WARNING: missing raw source {src}")


# 1. Verified CC0 16x16 Honeyfield copies
hf = "Honeyfield_Free_Cozy_Farm_Starter/Free_Cozy_Farm_Pixel_Starter_Honeyfield"
honey_copies = [
    (f"{hf}/Honeyfield_Farm_Tools_FREE_Sample/Sprites/fences/fence_log_h.png", "verified/fence_h.png", "Z1 farm", "Fence horizontal"),
    (f"{hf}/Honeyfield_Farm_Tools_FREE_Sample/Sprites/fences/fence_log_v.png", "verified/fence_v.png", "Z1 farm", "Fence vertical"),
    (f"{hf}/Honeyfield_Farm_Tools_FREE_Sample/Sprites/fences/fence_log_corner.png", "verified/fence_corner.png", "Z1 farm", "Fence corner"),
    (f"{hf}/Honeyfield_Farm_Tools_FREE_Sample/Sprites/fences/gate_log_h_shut.png", "verified/gate_shut.png", "Z1 farm", "Fence gate"),
    (f"{hf}/Honeyfield_Farm_Tools_FREE_Sample/Sprites/storage/chest_oak_shut.png", "verified/chest_oak.png", "Z1/Z3", "Storage chest"),
    (f"{hf}/Honeyfield_Farm_Tools_FREE_Sample/Sprites/tools/bucket_wood_water.png", "verified/bucket_water.png", "Z1/Z4", "Well/farm bucket"),
    (f"{hf}/Honeyfield_Core_Nature_FREE/Sprites/spring/wood/oak_stump.png", "verified/oak_stump.png", "Z4 woods", "Tree stump"),
    (f"{hf}/Honeyfield_Core_Nature_FREE/Sprites/spring/rocks/pebbles_2.png", "verified/pebbles.png", "Z2-B/Z4", "Path pebbles"),
    (f"{hf}/Honeyfield_Core_Nature_FREE/Sprites/spring/cover/lily_1.png", "verified/lily.png", "Z1/Z2-B", "Pond lily"),
    (f"{hf}/Honeyfield_Core_Nature_FREE/Sprites/spring/flowers/tulip_bud.png", "verified/tulip_bud.png", "Z2-B", "Meadow flower"),
    (f"{hf}/Honeyfield_Core_Nature_FREE/Animations/spring/critters/bird_sparrow_hop_right_strip.png", "verified/sparrow_strip.png", "Z2-B/Z4", "Ambient bird"),
    (f"{hf}/Honeyfield_Market_FREE_Sample/Sprites/stalls/stall_produce_red_empty.png", "verified/stall_empty.png", "Z2-A", "Stall prop"),
    (f"{hf}/Honeyfield_Market_FREE_Sample/Sprites/furniture/lamp_post.png", "verified/lamp_post.png", "Z2-A/Z2-B", "CC0 lamppost"),
    (f"{hf}/Honeyfield_Market_FREE_Sample/Sprites/containers/barrel_lying.png", "verified/barrel.png", "Z2-A/Z3", "Barrel prop"),
    (f"{hf}/Honeyfield_Market_FREE_Sample/Sprites/containers/crate_apple.png", "verified/crate_apple.png", "Z2-A", "Crate prop"),
    (f"{hf}/Honeyfield_Market_FREE_Sample/Sprites/festival/span_pole.png", "verified/span_pole.png", "Z2-A", "Festival bunting pole"),
    (f"{hf}/Honeyfield_Market_FREE_Sample/Animations/cloth_span_summer_5_strip.png", "verified/bunting_strip.png", "Z2-A", "Festival bunting"),
    (f"{hf}/Honeyfield_Market_FREE_Sample/Tilesets/grass_on_paving_spring.png", "verified/paving_tiles.png", "Z2-A/Z2-B", "CC0 paving/grass tiles"),
    (f"{hf}/Honeyfield_Core_Nature_FREE/Tilesets/spring/dirt_in_grass.png", "verified/dirt_in_grass.png", "Z2-B/Z4", "CC0 dirt/grass tiles"),
    (f"{hf}/Honeyfield_Core_Nature_FREE/Tilesets/spring/water_in_grass.png", "verified/water_in_grass.png", "Z2-B/Z4", "CC0 water/grass tiles"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/documents/letter.png", "verified/icon_letter.png", "UI/Journal", "Letter icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/documents/clock.png", "verified/icon_clock.png", "UI/HUD", "Clock/forecast icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/materials/wood.png", "verified/icon_wood.png", "UI/Bag", "Wood icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/materials/stone.png", "verified/icon_stone.png", "UI/Bag", "Stone icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/materials/plank.png", "verified/icon_plank.png", "UI/Bag", "Plank icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/pantry/cake_slice.png", "verified/icon_cake.png", "UI/Keepsake", "Carrot cake icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/pantry/coffee_cup.png", "verified/icon_cocoa.png", "UI/Keepsake", "Cocoa/tea icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/pantry/bread.png", "verified/icon_bread.png", "UI/Keepsake", "Bakery icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/pantry/cheese.png", "verified/icon_cheese.png", "UI/Keepsake", "Cheese icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/flowers/flower_pink.png", "verified/icon_flower_pink.png", "UI/Keepsake", "Rain blossom icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/flowers/sunflower.png", "verified/icon_sunflower.png", "UI/Keepsake", "Flower icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/gems/gem_ruby.png", "verified/icon_gem_ruby.png", "UI/Keepsake", "Gem/shard icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/treasure/key_gold.png", "verified/icon_key_gold.png", "UI/Keepsake", "Key icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/harvest/strawberry.png", "verified/icon_berry.png", "UI/Bag", "Berry icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/nature/sun.png", "verified/icon_sun.png", "UI/HUD", "Sun icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/Icons/Sprites/nature/cloud.png", "verified/icon_cloud.png", "UI/HUD", "Cloud icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/UI/Sprites/hud/weather_sunny.png", "verified/weather_sunny.png", "UI/HUD", "Sunny HUD icon"),
    (f"{hf}/Honeyfield_UI_Icons_FREE_Sample/UI/Sprites/hud/weather_rain.png", "verified/weather_rain.png", "UI/HUD", "Rain HUD icon"),
]
for s, d, z, r in honey_copies:
    copy_raw(s, d, "Honeyfield (CC0 1.0)", z, r)

# 2. Verified Commercial-OK 32x32 sheets for Z5 Highgate Market
market_copies = [
    ("summer_plains_v1_0_standard/summer_plains_v1.0_standard/tiles.png", "market_32/sp_tiles.png", "Summer Plains 1.0", "Z5 market", "32x32 ground & path tiles"),
    ("summer_plains_v1_0_standard/summer_plains_v1.0_standard/assets.png", "market_32/sp_assets.png", "Summer Plains 1.0", "Z5 market", "32x32 buildings & market props"),
    ("summer_plains_water_animation_demo/water_animation_demo/water_animation_demo.png", "market_32/sp_water_anim.png", "Summer Plains Water Demo", "Z5 market", "32x32 animated canal water"),
    ("summer_plains_character_demo/character_demo/character_demo.png", "market_32/sp_merchant.png", "Summer Plains Char Demo", "Z5 market", "Merchant character"),
    ("32rogues_0_5_0/32rogues/rogues.png", "market_32/rogues.png", "32rogues 0.5.0", "Z5 market", "32x32 traveler sprites"),
    ("32rogues_0_5_0/32rogues/items.png", "market_32/items.png", "32rogues 0.5.0", "Z5 market", "32x32 market item icons"),
    ("32rogues_0_5_0/32rogues/tiles.png", "market_32/r32_tiles.png", "32rogues 0.5.0", "Z5 market", "32x32 wall/gate/cobble tiles"),
]
for s, d, p, z, r in market_copies:
    copy_raw(s, d, p, z, r)


# 3. Original CC0 16x16 pixel art helpers
def new_img(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def save_orig(im, rel, scene_use, role):
    dst = os.path.join(ORIGINAL, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    im.save(dst)
    usage_rows.append(("Original TinyValley (CC0)", f"assets/original/{rel}", scene_use, role, "OK"))


def px(im, x, y, col):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def rect(im, x, y, w, h, col):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(im, xx, yy, col)


def outline_circle(im, cx, cy, r, fill, border):
    for y in range(im.height):
        for x in range(im.width):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if d2 <= r * r:
                px(im, x, y, border if d2 >= (r - 1.2) ** 2 else fill)


# Forage & crop 16x16 sprites
# Golden pumpkin
gp = new_img(16, 16)
outline_circle(gp, 8, 9, 5.5, (248, 200, 48, 255), (160, 105, 16, 255))
rect(gp, 7, 2, 2, 3, (90, 140, 50, 255))
px(gp, 6, 7, (255, 240, 160, 255))
px(gp, 7, 7, (255, 240, 160, 255))
save_orig(gp, "golden_pumpkin.png", "Z1/Z5/UI", "Golden pumpkin crop & icon")

# Berry bush / item
ber = new_img(16, 16)
outline_circle(ber, 6, 10, 3.2, (195, 45, 75, 255), (110, 20, 45, 255))
outline_circle(ber, 10, 10, 3.2, (215, 55, 85, 255), (110, 20, 45, 255))
outline_circle(ber, 8, 7, 3.2, (225, 65, 95, 255), (110, 20, 45, 255))
rect(ber, 6, 3, 4, 2, (70, 150, 60, 255))
save_orig(ber, "forage_berry.png", "Z4 woods", "Wild berry forage")

# Mushroom
mush = new_img(16, 16)
rect(mush, 6, 9, 4, 5, (238, 222, 195, 255))
rect(mush, 6, 9, 1, 5, (185, 160, 130, 255))
outline_circle(mush, 8, 7, 5.0, (205, 72, 56, 255), (120, 35, 28, 255))
rect(mush, 3, 9, 10, 3, (0, 0, 0, 0))
rect(mush, 6, 9, 4, 5, (238, 222, 195, 255))
px(mush, 6, 5, (255, 245, 225, 255))
px(mush, 10, 6, (255, 245, 225, 255))
save_orig(mush, "forage_mushroom.png", "Z4 woods", "Woodland mushroom forage")

# Herb
herb = new_img(16, 16)
for dx, dy in [(8, 12), (7, 10), (6, 8), (8, 9), (10, 8), (9, 6), (7, 5)]:
    rect(herb, dx - 1, dy - 1, 3, 3, (78, 165, 82, 255))
rect(herb, 7, 12, 2, 3, (60, 115, 50, 255))
px(herb, 6, 7, (140, 220, 120, 255))
px(herb, 10, 7, (140, 220, 120, 255))
save_orig(herb, "forage_herb.png", "Z4 woods", "Wild herb forage")

# Wood bundle
wd = new_img(16, 16)
rect(wd, 2, 8, 12, 5, (150, 98, 55, 255))
rect(wd, 3, 9, 10, 3, (182, 125, 75, 255))
rect(wd, 4, 5, 8, 4, (132, 84, 46, 255))
rect(wd, 5, 6, 6, 2, (165, 110, 65, 255))
px(wd, 12, 10, (220, 180, 130, 255))
save_orig(wd, "forage_wood.png", "Z4 woods", "Fallen wood forage")

# Woods 16x16 tileset (8x2 = 128x32: moss grass variants, path, water)
wt = new_img(128, 32)
for i in range(4):
    rect(wt, i * 16, 0, 16, 16, (62, 108, 68, 255))
    px(wt, i * 16 + 3 + i, 4, (78, 130, 82, 255))
    px(wt, i * 16 + 10, 11 - i, (50, 90, 56, 255))
for i in range(4, 8):
    rect(wt, i * 16, 0, 16, 16, (124, 104, 78, 255))
    px(wt, i * 16 + 4, 5, (145, 124, 96, 255))
    px(wt, i * 16 + 11, 12, (105, 86, 64, 255))
for i in range(4):
    rect(wt, i * 16, 16, 16, 16, (58, 112, 138, 255))
    rect(wt, i * 16 + 2 + i * 2, 21, 5, 1, (118, 182, 206, 255))
save_orig(wt, "woods_tiles.png", "Z4 woods", "16x16 Hushwood ground/path/water tiles")

# Interior 16x16 tileset (6x2 = 96x32: wood floor, rug, wall, trim)
it = new_img(96, 32)
for i in range(3):
    rect(it, i * 16, 0, 16, 16, (186, 138, 92, 255))
    for y in (0, 8):
        rect(it, i * 16, y, 16, 1, (145, 102, 65, 255))
    px(it, i * 16 + 7, 4, (145, 102, 65, 255))
# cozy rug tile
rect(it, 48, 0, 16, 16, (176, 82, 72, 255))
rect(it, 50, 2, 12, 12, (224, 178, 108, 255))
rect(it, 52, 4, 8, 8, (188, 92, 78, 255))
# wall tiles
rect(it, 64, 0, 16, 16, (228, 212, 182, 255))
rect(it, 64, 12, 16, 4, (128, 88, 56, 255))
rect(it, 80, 0, 16, 16, (108, 72, 46, 255))
# stone floor for shop/cottage
for i in range(3):
    rect(it, i * 16, 16, 16, 16, (152, 146, 136, 255))
    rect(it, i * 16, 16, 16, 1, (122, 116, 108, 255))
save_orig(it, "interior_tiles.png", "Z3 interiors", "16x16 interior floor/wall/rug tiles")

# World props (16x16 or 32x32)
def make_well(lit=False):
    w = new_img(32, 32)
    outline_circle(w, 16, 20, 11, (130, 136, 142, 255), (72, 76, 84, 255))
    outline_circle(w, 16, 20, 7, (34, 42, 54, 255), (86, 92, 100, 255))
    rect(w, 6, 4, 3, 18, (112, 76, 44, 255))
    rect(w, 23, 4, 3, 18, (112, 76, 44, 255))
    rect(w, 5, 3, 22, 3, (136, 94, 54, 255))
    rect(w, 15, 6, 2, 4, (90, 95, 105, 255))
    if lit:
        outline_circle(w, 16, 13, 4, (255, 225, 115, 255), (230, 150, 50, 255))
    return w

save_orig(make_well(False), "lantern_well.png", "Z4 woods", "Dry Lantern Well")
save_orig(make_well(True), "lantern_well_lit.png", "Z4 woods", "Lit Wayfinder Lantern Well")

# Moss Shrine
sh = new_img(32, 32)
outline_circle(sh, 16, 20, 11, (92, 138, 86, 255), (56, 86, 54, 255))
rect(sh, 11, 10, 10, 12, (138, 142, 134, 255))
rect(sh, 10, 8, 12, 3, (96, 152, 88, 255))
rect(sh, 13, 14, 6, 4, (78, 84, 80, 255))
save_orig(sh, "moss_shrine.png", "Z4 woods", "Moss Shrine")

# Tall standing stone & 4th stone
st = new_img(16, 24)
rect(st, 3, 4, 10, 18, (140, 145, 150, 255))
rect(st, 5, 2, 6, 2, (158, 162, 166, 255))
rect(st, 4, 14, 8, 6, (88, 136, 78, 255))
save_orig(st, "standing_stone.png", "Z4 woods", "Three Stones monument")

st4 = st.copy()
rect(st4, 6, 10, 4, 6, (235, 205, 110, 255))
save_orig(st4, "fourth_stone.png", "Z4 woods", "Hidden Fourth Stone")

# Hollow stump with tiny door
hst = new_img(24, 20)
rect(hst, 4, 6, 16, 12, (124, 82, 48, 255))
rect(hst, 6, 4, 12, 3, (164, 122, 80, 255))
rect(hst, 9, 11, 6, 7, (84, 52, 30, 255))
px(hst, 13, 14, (230, 195, 70, 255))
save_orig(hst, "hollow_stump.png", "Z4 woods", "Hollow Stump nook")

# Fairy ring
fr = new_img(32, 24)
for mx, my in [(6, 12), (10, 6), (20, 6), (25, 12), (20, 18), (10, 18)]:
    rect(fr, mx, my + 1, 2, 3, (235, 224, 200, 255))
    rect(fr, mx - 1, my - 1, 4, 2, (205, 85, 80, 255))
save_orig(fr, "fairy_ring.png", "Z4 woods", "Fairy Ring nook")

# Whistling Bridge
br = new_img(48, 32)
rect(br, 0, 4, 48, 24, (148, 102, 58, 255))
for x in range(2, 48, 6):
    rect(br, x, 4, 1, 24, (108, 70, 38, 255))
rect(br, 0, 2, 48, 3, (176, 128, 78, 255))
rect(br, 0, 27, 48, 3, (176, 128, 78, 255))
save_orig(br, "whistling_bridge.png", "Z2-B meadow", "Whistling Bridge")

# Rain garden flowers
rg = new_img(32, 24)
for fx, fy, fc in [(6, 8, (110, 175, 240, 255)), (15, 6, (150, 205, 255, 255)), (24, 10, (130, 190, 250, 255)), (11, 16, (180, 220, 255, 255)), (21, 17, (110, 175, 240, 255))]:
    rect(rg, fx, fy + 2, 2, 3, (70, 140, 75, 255))
    rect(rg, fx - 1, fy, 4, 3, fc)
    px(rg, fx, fy + 1, (255, 245, 175, 255))
save_orig(rg, "rain_garden.png", "Z2-B meadow", "Rain Garden blossoms")

# Old pump, Bell, Bench, Signpost, Cart, Kettle, Bed, Bookshelf, Armchair, Keepsake Shelf
pump = new_img(16, 20)
rect(pump, 5, 6, 6, 12, (110, 120, 130, 255))
rect(pump, 3, 4, 10, 3, (140, 150, 160, 255))
rect(pump, 10, 9, 4, 2, (90, 100, 110, 255))
save_orig(pump, "old_pump.png", "Z1 farm", "Old water pump")

bell = new_img(16, 16)
rect(bell, 7, 2, 2, 3, (110, 74, 42, 255))
rect(bell, 5, 5, 6, 6, (226, 186, 74, 255))
rect(bell, 4, 10, 8, 2, (242, 208, 102, 255))
save_orig(bell, "tin_bell.png", "Z1 farm", "Porch tin bell")

bench = new_img(32, 16)
rect(bench, 2, 4, 28, 8, (162, 108, 62, 255))
rect(bench, 2, 4, 28, 2, (192, 136, 84, 255))
rect(bench, 4, 12, 3, 4, (108, 70, 38, 255))
rect(bench, 25, 12, 3, 4, (108, 70, 38, 255))
save_orig(bench, "bench_wood.png", "Z1/Z2-B", "Wooden bench")

sign = new_img(16, 20)
rect(sign, 7, 10, 2, 9, (112, 74, 42, 255))
rect(sign, 2, 3, 12, 8, (186, 138, 84, 255))
rect(sign, 4, 5, 8, 1, (102, 66, 36, 255))
rect(sign, 4, 7, 6, 1, (102, 66, 36, 255))
save_orig(sign, "sign_post.png", "Z1/Z2-B/Z4", "Wooden signpost")

cart = new_img(32, 24)
rect(cart, 4, 6, 22, 10, (164, 112, 64, 255))
rect(cart, 6, 8, 18, 6, (196, 146, 94, 255))
outline_circle(cart, 9, 18, 4, (96, 64, 38, 255), (56, 36, 20, 255))
outline_circle(cart, 21, 18, 4, (96, 64, 38, 255), (56, 36, 20, 255))
save_orig(cart, "cart_fixed.png", "Z2-B/Z3", "Tobi's repaired cart")

bed = new_img(24, 32)
rect(bed, 2, 2, 20, 28, (132, 84, 48, 255))
rect(bed, 4, 4, 16, 8, (244, 236, 216, 255))
rect(bed, 4, 12, 16, 15, (194, 98, 86, 255))
save_orig(bed, "bed.png", "Z3 interiors", "Bed")

bs = new_img(32, 32)
rect(bs, 2, 2, 28, 28, (128, 82, 46, 255))
for ry in (5, 13, 21):
    rect(bs, 4, ry, 24, 6, (72, 44, 24, 255))
    for bx, col in [(5, (186, 72, 64, 255)), (9, (84, 146, 92, 255)), (13, (214, 168, 74, 255)), (18, (88, 124, 186, 255)), (22, (164, 98, 142, 255))]:
        rect(bs, bx, ry + 1, 3, 5, col)
save_orig(bs, "bookshelf.png", "Z3 interiors", "Bookshelf")

ket = new_img(16, 16)
outline_circle(ket, 8, 9, 4.5, (210, 120, 62, 255), (120, 62, 28, 255))
rect(ket, 6, 3, 4, 2, (230, 175, 92, 255))
save_orig(ket, "lucky_kettle.png", "Z3 interiors", "Gran's lucky kettle")

shelf = new_img(32, 16)
rect(shelf, 2, 4, 28, 4, (144, 96, 54, 255))
rect(shelf, 5, 1, 4, 3, (230, 180, 90, 255))
rect(shelf, 12, 1, 4, 3, (120, 180, 220, 255))
rect(shelf, 20, 1, 4, 3, (210, 110, 120, 255))
save_orig(shelf, "keepsake_shelf.png", "Z3 interiors", "Keepsake shelf")

chair = new_img(20, 20)
rect(chair, 3, 4, 14, 13, (172, 86, 74, 255))
rect(chair, 5, 8, 10, 6, (210, 120, 102, 255))
save_orig(chair, "armchair.png", "Z3 interiors", "Cozy armchair")

# Hush-sprite & paper lantern & sparkle glint
hs = new_img(16, 16)
outline_circle(hs, 8, 8, 4, (195, 245, 220, 255), (110, 210, 180, 255))
px(hs, 7, 8, (50, 80, 70, 255))
px(hs, 9, 8, (50, 80, 70, 255))
save_orig(hs, "hush_sprite.png", "Z4 woods", "Hush-sprite")

pl = new_img(16, 16)
outline_circle(pl, 8, 8, 5, (250, 196, 92, 255), (190, 100, 40, 255))
rect(pl, 7, 2, 2, 2, (110, 70, 35, 255))
save_orig(pl, "paper_lantern.png", "Z2/Z5/UI", "Paper lantern")

# Shards & Keepsake icons (16x16)
def make_shard(col_a, col_b, name, role):
    s = new_img(16, 16)
    for y in range(2, 14):
        w = 6 - abs(y - 8)
        rect(s, 8 - w, y, w * 2, 1, col_a)
    rect(s, 7, 5, 2, 5, col_b)
    save_orig(s, name, "UI/Story", role)

make_shard((245, 165, 72, 255), (255, 232, 156, 255), "shard_hearth.png", "Hearth Shard icon")
make_shard((102, 178, 242, 255), (206, 238, 255, 255), "shard_ledger.png", "Ledger Shard icon")
make_shard((208, 216, 232, 255), (255, 255, 255, 255), "shard_riddle.png", "Riddle Shard icon")

# Simple crisp 16x16 icon for general keepsakes/glints
glint = new_img(16, 16)
rect(glint, 7, 3, 2, 10, (255, 242, 148, 255))
rect(glint, 3, 7, 10, 2, (255, 242, 148, 255))
rect(glint, 6, 6, 4, 4, (255, 255, 225, 255))
save_orig(glint, "glint.png", "All zones", "Interactive glint cue")

# Ambient villager 16x24 sprite sheets (compatible with TVArt.character_frames: 96x192 = 6 cols x 8 rows of 16x24)
def make_char_sheet(coat, hair, skin, name, role):
    sheet = new_img(96, 192)
    for row in range(8):
        frames = 4 if row < 4 else 6
        dir_idx = row % 4  # 0:down, 1:left, 2:right, 3:up
        for col in range(frames):
            ox, oy = col * 16, row * 24
            bob = 1 if (row >= 4 and col % 2 == 1) else 0
            # shadow
            rect(sheet, ox + 5, oy + 21, 6, 2, (40, 30, 20, 90))
            # legs
            lx = 5 if (row < 4 or col % 2 == 0) else 6
            rx = 9 if (row < 4 or col % 2 == 0) else 8
            rect(sheet, ox + lx, oy + 17 + bob, 2, 4, (75, 55, 42, 255))
            rect(sheet, ox + rx, oy + 17 - bob, 2, 4, (75, 55, 42, 255))
            # torso / coat
            rect(sheet, ox + 4, oy + 11 + bob, 8, 7, coat)
            # head
            rect(sheet, ox + 4, oy + 4 + bob, 8, 7, skin)
            # hair
            rect(sheet, ox + 4, oy + 3 + bob, 8, 3, hair)
            if dir_idx == 3:
                rect(sheet, ox + 4, oy + 5 + bob, 8, 5, hair)
            elif dir_idx == 0:
                px(sheet, ox + 6, oy + 8 + bob, (40, 30, 25, 255))
                px(sheet, ox + 9, oy + 8 + bob, (40, 30, 25, 255))
            elif dir_idx == 1:
                px(sheet, ox + 5, oy + 8 + bob, (40, 30, 25, 255))
            else:
                px(sheet, ox + 10, oy + 8 + bob, (40, 30, 25, 255))
    save_orig(sheet, f"chars/{name}.png", "Z2/Z5", role)

make_char_sheet((82, 132, 194, 255), (156, 94, 52, 255), (242, 204, 174, 255), "dill", "Postmaster Dill")
make_char_sheet((226, 212, 192, 255), (122, 68, 42, 255), (236, 194, 162, 255), "hobb", "Baker Hobb")
make_char_sheet((162, 102, 156, 255), (218, 218, 224, 255), (238, 202, 176, 255), "pim", "Granny Pim")
make_char_sheet((112, 118, 128, 255), (64, 54, 48, 255), (238, 204, 178, 255), "quill", "Land Agent Quill")
make_char_sheet((98, 76, 148, 255), (46, 38, 66, 255), (228, 190, 166, 255), "sable", "Fortune Teller Sable")
make_char_sheet((114, 138, 86, 255), (118, 86, 60, 255), (232, 192, 160, 255), "bram", "Hired Helper Bram")
make_char_sheet((206, 126, 74, 255), (94, 56, 36, 255), (244, 208, 178, 255), "pip", "Hired Helper Pip")
make_char_sheet((86, 154, 128, 255), (168, 96, 56, 255), (240, 206, 180, 255), "rowan", "Hired Helper Rowan")
make_char_sheet((92, 112, 162, 255), (64, 52, 74, 255), (236, 198, 172, 255), "tess", "Hired Helper Tess")

# Help Board prop (16x24 CC0 original)
hb = new_img(16, 24)
rect(hb, 3, 12, 2, 11, (108, 70, 38, 255))
rect(hb, 11, 12, 2, 11, (108, 70, 38, 255))
rect(hb, 1, 3, 14, 11, (148, 98, 54, 255))
rect(hb, 2, 4, 12, 9, (214, 176, 118, 255))
rect(hb, 3, 5, 4, 4, (246, 238, 212, 255))
rect(hb, 9, 6, 4, 3, (238, 226, 194, 255))
rect(hb, 4, 10, 6, 2, (242, 232, 202, 255))
px(hb, 4, 5, (190, 72, 64, 255))
px(hb, 10, 6, (72, 134, 186, 255))
save_orig(hb, "help_board.png", "Z2-A village", "Seed stall Help Board")

# Write assets/ASSET_USAGE.md
lines = [
    "# TinyValley Asset Usage Log",
    "",
    "Tracks verified and original assets added alongside the pre-existing baseline.",
    "Protected `assets/chars/player.png` was left untouched; see `LICENSES.md` for pre-existing baseline provenance.",
    "",
    "| Pack / Source | File (res://) | Used in | Role | License OK? |",
    "|---|---|---|---|---|",
]
for pack, path, scene_use, role, ok in usage_rows:
    lines.append(f"| {pack} | `{path}` | {scene_use} | {role} | {ok} |")

with open(os.path.join(ASSETS, "ASSET_USAGE.md"), "w") as f:
    f.write("\n".join(lines) + "\n")

print(f"Prepared {len(usage_rows)} verified/original asset entries and wrote assets/ASSET_USAGE.md")

