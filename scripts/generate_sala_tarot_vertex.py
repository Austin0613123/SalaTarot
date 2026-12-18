#!/usr/bin/env python3
"""
Sala (@sala_tarot) 78 張韋特塔羅牌 — Google Cloud Vertex AI (ADC) 正式批量生圖腳本
- 使用本機 Google Cloud ADC 預設憑證（無需免費 API Key）
- 優先連線 location="us-central1"，若該區域暫無模型則自動切換至 location="global"
- 模型：gemini-3.1-flash-image-preview（固定 2:3 直式塔羅比例）
- 傳入基準參考牌圖（major_00_fool.jpg）鎖定奶油粉彩手繪畫風與雙線圓角星芒邊框
- 支援斷點續傳（自動跳過 Assets.xcassets 中已存在的牌面）與每次請求間隔 time.sleep(3)

用法：
  # 測試生成 2 張（愚者、魔術師）至 scripts/vertex_test_preview/（不覆蓋既有資產）
  ./scripts/.venv/bin/python scripts/generate_sala_tarot_vertex.py --test

  # 斷點續傳批量生成剩餘全部缺少的牌面並直接匯入 Assets.xcassets
  ./scripts/.venv/bin/python scripts/generate_sala_tarot_vertex.py --all
"""

from __future__ import annotations

import argparse
import io
import json
import os
import sys
import time
from pathlib import Path
from typing import Any

from google import genai
from google.genai import errors as genai_errors
from google.genai import types
from PIL import Image

PROJECT_ID = "project-a990a864-fcaa-4895-b2a"
MODEL_CHAIN = [
    ("us-central1", "gemini-2.5-flash-image"),
    ("global", "gemini-2.5-flash-image"),
]
REQUEST_INTERVAL_SEC = 5

WORKSPACE = Path("/Users/austin/Desktop/塔羅牌")
DATA_DIR = WORKSPACE / "RiderWaiteTarot" / "Data"
ASSETS_DIR = WORKSPACE / "RiderWaiteTarot" / "Resources" / "Assets.xcassets"
STYLE_REF_PATH = ASSETS_DIR / "major_00_fool.imageset" / "major_00_fool.jpg"
TEST_OUT_DIR = WORKSPACE / "scripts" / "vertex_test_preview"

STYLE_BIBLE = """
STRICT STYLE REFERENCE & ART DIRECTION (MUST MATCH THE ATTACHED REFERENCE TAROT CARD IDENTICALLY):
- Full-bleed vertical 2:3 tarot card illustration filling the ENTIRE canvas edge-to-edge on warm cream-ivory matte paper (#FAF8F2). NO wooden table, NO outer shadow, NO mockup, NO white outer border.
- Draw the EXACT same delicate espresso-brown (#3E2F26) rounded-rectangle frame border with tiny four-point sparkle stars and dots at the four corners, matching the attached reference card.
- Fine, clean, gentle hand-drawn espresso-brown (#3E2F26) ink linework in cozy indie botanical editorial book-illustration style (never harsh black, never dark gothic, never neon).
- Soft translucent Morandi watercolor / gouache pastel fills: buttercream yellow, muted sage green, dusty lavender, soft dusty rose-apricot, warm tan/terracotta, leaving airy cream paper breathing room.
- ABSOLUTELY NO TEXT, NO LETTERS, NO ROMAN NUMERALS, NO NUMBERS, NO SIGNATURES anywhere inside the image.
- Faithful, poetic 1909 Rider-Waite Tarot iconography.
""".strip()

# 針對全套 78 張提供精準 1909 韋特畫面構圖描述（若某張未列則自動使用 JSON 內的經典 symbolism）
CUSTOM_VISUAL_PROMPTS: dict[str, str] = {
    "major_00_fool": "The Fool: A carefree joyful young traveler in a soft buttercream and sage floral tunic stepping lightly near a sunlit pastel cliff edge, carrying a small wooden staff with a cream bundle over one shoulder and a white rose in the other hand, accompanied by a cute little fluffy cream-white dog leaping playfully beside them under a radiant warm sun and pastel hills.",
    "major_01_magician": "The Magician: A poised young mystic in a cream robe draped with a dusty-rose cloak standing before a simple wooden altar displaying a golden cup, a wooden wand, a slender sword, and a carved pentacle coin; one hand raises a small wand skyward and the other points gently toward the blooming garden of pastel roses and lilies below, with a delicate golden infinity lemniscate floating above their head.",
    "minor_wands_11_page": "Page of Wands: A bright, enthusiastic young page in a warm buttercream tunic patterned with tiny cute terracotta salamander motifs and a feathered beret hat, standing in a gentle sunlit desert-hill landscape with small distant pyramids, holding one tall sprouting wooden wand upright with both hands and gazing up at its green leaves with curiosity.",
    "minor_wands_12_knight": "Knight of Wands: A spirited, courageous young knight in soft cream-silver armor draped with a buttercream tabard with tiny terracotta salamander motifs and apricot plumes on the helmet, riding a rearing warm chestnut-cream horse across gentle sunlit desert dunes with small distant pyramids, holding one sprouting wooden wand high.",
    "minor_wands_13_queen": "Queen of Wands: A radiant, warm-hearted queen wearing a buttercream-yellow gown and soft ivory cloak, crowned with a delicate floral-gold circlet, seated gracefully on a cream-stone throne carved with tiny lions; she holds a blooming sunflower in her left hand and a tall sprouting wooden wand in her right hand, with a sleek adorable charcoal-espresso black cat sitting calmly at her feet.",
    "minor_wands_14_king": "King of Wands: A confident, visionary king wearing a dusty-terracotta robe over a warm buttercream tunic patterned with tiny lions and salamanders and a flame-motif gold crown, seated on a cream-stone throne decorated with carved lions; he holds a tall sprouting wooden wand upright in his right hand, with a small friendly terracotta salamander curled beside his throne.",
    "minor_cups_01_ace": "Ace of Cups: A serene graceful hand emerging from a soft cream cloud holding an ornate pastel-gold chalice overflowing with five shimmering pastel-blue water streams into a tranquil lotus pond below, while a gentle white dove descends toward the cup surrounded by tiny glowing water droplets.",
    "minor_cups_02_two": "Two of Cups: Two warm-hearted figures in sage and dusty-rose tunics facing each other gently in a sunlit meadow, each raising a golden chalice in an affectionate toast beneath a floating winged pastel-gold lion head and twin intertwined caduceus serpents, with a cozy pastel cottage on a distant hill.",
    "minor_cups_03_three": "Three of Cups: Three joyful friends wearing flowing pastel sage, buttercream, and dusty-rose dresses dancing in a graceful circle in a bountiful autumn garden filled with pumpkins, grapes, and wildflowers, raising three golden chalices high in celebration.",
    "minor_cups_04_four": "Four of Cups: A contemplative figure seated peacefully cross-legged beneath a leafy sage tree on a soft hilltop with arms folded, looking pensively at three golden chalices lined on the grass in front while a gentle hand from a soft cloud offers a fourth glowing chalice from the side.",
    "minor_cups_05_five": "Five of Cups: A solitary figure in a muted dusty-lavender cloak standing with bowed head beside a gentle pastel river, looking down at three spilled chalices on the grass while two upright golden chalices remain intact right behind them, with a stone arched bridge leading to a warm sunlit cottage across the stream.",
    "minor_cups_06_six": "Six of Cups: In a nostalgic sunlit courtyard of a charming pastel village, a gentle older child offers a golden chalice overflowing with white star-shaped flowers to a younger child, surrounded by five other flower-filled golden chalices resting on stone pedestals and soft grass.",
    "minor_cups_07_seven": "Seven of Cups: A silhouetted dreamer seen from behind gazing in wonder at seven golden chalices floating on fluffy cream clouds, each cup holding a tiny poetic symbol: a pastel castle, shimmering jewels, a laurel wreath, a gentle little dragon, glowing light, a soft veiled figure, and a curled little serpent.",
    "minor_cups_08_eight": "Eight of Cups: Seen from behind under a peaceful twilight lavender sky with a crescent moon and soft full-moon halo, a quiet traveler in a dusty-rose cloak walks upward with a wooden staff along a rocky pastel mountain path, leaving eight neatly stacked golden chalices behind by the calm shore.",
    "minor_cups_09_nine": "Nine of Cups: A content, smiling figure in a warm cream tunic and dusty-rose beret sitting comfortably with folded arms on a wooden bench, with nine gleaming golden chalices arranged proudly in a neat curved row on a pastel blue-draped table behind them.",
    "minor_cups_10_ten": "Ten of Cups: A joyful loving couple standing arm in arm with arms raised toward a soft pastel rainbow arched across a warm cream sky holding ten gleaming golden chalices, while two children dance happily on a sunlit sage-green meadow near a cozy riverside cottage.",
    "minor_cups_11_page": "Page of Cups: A gentle, dreamy young page in a soft lavender-blue tunic patterned with tiny floral motifs and a charming folded beret, standing by calm pastel-blue ocean waves holding a golden chalice with a cute little surprised fish peeking playfully out of the cup.",
    "minor_cups_12_knight": "Knight of Cups: A graceful romantic knight in soft cream-silver armor with winged boots and helmet, draped in a pastel blue-and-apricot fish-patterned cloak, riding a calm white horse beside a winding river and pastel hills while extending a single golden chalice forward.",
    "minor_cups_13_queen": "Queen of Cups: A serene empathetic queen in flowing pearlescent cream and seafoam-blue robes seated on a carved stone throne at the water's edge, gazing tenderly with both hands cradling an ornate lidded golden chalice, surrounded by smooth pastel pebbles and calm rippling water.",
    "minor_cups_14_king": "King of Cups: A calm, emotionally wise king in soft ocean-blue and buttercream robes wearing a delicate gold crown, seated steadily on a stone throne floating atop gentle pastel waves; he holds a golden chalice in his right hand and a short golden scepter in his left, with a tiny leaping fish and distant sailboat behind.",
    "minor_swords_01_ace": "Ace of Swords: A graceful hand emerging from a soft cream cloud gripping a gleaming slender upright silver-cream sword whose tip pierces a delicate golden crown adorned with a tiny sage olive branch and palm frond, above tranquil pastel-lavender mountain peaks.",
    "minor_swords_02_two": "Two of Swords: A calm blindfolded figure in a flowing cream robe seated peacefully on a stone bench by a tranquil moonlit sea, holding two slender silver swords crossed evenly over their chest in quiet balance under a slender crescent moon.",
    "minor_swords_03_three": "Three of Swords: A poetic botanical-minimalist pastel illustration of a soft dusty-rose heart suspended gently against cream-lavender rain clouds with delicate falling droplets, pierced cleanly by three slender silver-espresso swords (poetic and gentle, never gory).",
    "minor_swords_04_four": "Four of Swords: A peaceful resting figure lying serenely with folded hands atop a quiet stone alcove bed inside a sunlit sanctuary, with three slender swords mounted neatly on the cream wall above and one sword resting horizontally below, lit by a soft pastel stained-glass window.",
    "minor_swords_05_five": "Five of Swords: A figure standing on a breezy pastel hillside holding three swords over their shoulder while two swords lie on the grass and two distant figures walk away quietly toward a calm lavender-blue sea beneath windswept cream clouds.",
    "minor_swords_06_six": "Six of Swords: A quiet ferryman gently poling a slender wooden boat carrying a cloaked passenger across calm pastel-blue water from slightly rippled waves toward a peaceful sunlit tree-lined shore, with six upright swords standing neatly in the front of the boat.",
    "minor_swords_07_seven": "Seven of Swords: A nimble figure in a buttercream and dusty-rose tunic tiptoeing away from pastel-striped festival tents in the distance, glancing back while carrying five slender swords in their arms and leaving two upright swords planted in the grass behind.",
    "minor_swords_08_eight": "Eight of Swords: A gently blindfolded figure in a soft dusty-rose dress wrapped loosely in a cream ribbon standing on a damp pastel path surrounded by eight upright swords planted in the ground around them, with a sunlit castle perched on a distant rocky hill.",
    "minor_swords_09_nine": "Nine of Swords: A figure sitting up in a cozy cream-quilted bed at night with hands gently covering their face in anxious reflection, while nine slender horizontal swords hang neatly along the muted lavender-slate wall behind them.",
    "minor_swords_10_ten": "Ten of Swords: A poetic, non-graphic symbolic scene of a cloaked figure resting face down on a quiet shore with ten slender swords lined neatly along their cloak, while a serene golden buttercream sunrise breaks brightly over calm pastel-blue waters and distant mountains.",
    "minor_swords_11_page": "Page of Swords: A curious, alert young page in a soft sage-and-cream tunic standing on a breezy green hilltop under swirling cream clouds and tiny soaring birds, holding a slender upright sword with both hands and glancing eagerly over their shoulder.",
    "minor_swords_12_knight": "Knight of Swords: A swift, focused knight in cream-silver armor with flowing dusty-rose cloak riding a galloping white horse across a windy pastel meadow beneath billowing clouds and birds, holding a slender sword raised forward.",
    "minor_swords_13_queen": "Queen of Swords: A poised, clear-minded queen in a soft sky-blue and cream-cloud robe seated upright on a carved stone throne adorned with tiny butterflies, holding one slender upright sword in her right hand and extending her left hand calmly in invitation under a clear sky with a lone bird.",
    "minor_swords_14_king": "King of Swords: A dignified, fair-minded king in muted lavender-blue and cream robes seated firmly on a stone throne carved with butterflies and crescent moons, holding an upright silver sword in his right hand against a crisp sunlit sky with gentle clouds and distant cypress trees.",
    "minor_pentacles_01_ace": "Ace of Pentacles: A graceful hand emerging from a soft cream cloud offering a gleaming warm-gold pentacle coin engraved with a delicate five-pointed star, hovering above a lush pastel garden archway covered in blooming pink roses and white lilies with gentle mountains beyond.",
    "minor_pentacles_02_two": "Two of Pentacles: A lighthearted agile figure in a soft terracotta-apricot tunic and tall cream hat balancing gracefully on one foot by rolling pastel ocean waves with tiny sailboats, juggling two golden pentacle coins linked by a flowing sage-green infinity ribbon.",
    "minor_pentacles_03_three": "Three of Pentacles: Inside a warm sunlit cream-stone studio archway decorated with three carved golden pentacles, a dedicated craftsperson stands on a wooden bench carving delicate stonework while two admiring companions hold architectural plans beside them.",
    "minor_pentacles_04_four": "Four of Pentacles: A composed figure wearing a modest crown and soft muted-rose cloak seated squarely on a stone bench in front of a tidy pastel town, holding one golden pentacle coin close to their chest, one balanced neatly atop their crown, and two resting under their feet.",
    "minor_pentacles_05_five": "Five of Pentacles: Two weary travelers wrapped in warm cream and sage shawls walking together gently through soft falling snow past a glowing warm-lit stained-glass church window adorned with five golden pentacles radiating welcoming buttercream light.",
    "minor_pentacles_06_six": "Six of Pentacles: A generous warm-hearted figure in a dusty-rose robe holding a balanced brass scale in one hand while kindly sharing golden coins with two grateful companions kneeling gently below, framed by six golden pentacles arranged neatly along the upper sky.",
    "minor_pentacles_07_seven": "Seven of Pentacles: A patient gardener in a soft sage-and-apricot tunic leaning thoughtfully on a wooden hoe, gazing fondly at a lush green vine bush bearing seven gleaming golden pentacles ripening in a sunlit meadow.",
    "minor_pentacles_08_eight": "Eight of Pentacles: A focused artisan in a warm cream shirt and dusty-rose apron seated at a tidy wooden workbench carefully engraving a golden pentacle coin with a tiny mallet and chisel, with six finished pentacles displayed neatly on a wooden post and one resting at their feet.",
    "minor_pentacles_09_nine": "Nine of Pentacles: An elegant, serene woman in a flowing buttercream gown patterned with tiny pastel blossoms strolling through a lush sunlit vineyard garden filled with purple grapes and nine golden pentacles, with a gentle hooded falcon perched gracefully on her gloved left hand.",
    "minor_pentacles_10_ten": "Ten of Pentacles: A warm multi-generational family gathering peacefully beneath a sunlit cream-stone archway adorned with ten golden pentacles arranged in a sacred tree pattern, with an elder seated beside two friendly cream dogs watching a loving couple and playful child.",
    "minor_pentacles_11_page": "Page of Pentacles: A studious, earnest young page in a sage-green tunic and dusty-rose beret standing in a flowering meadow beneath distant sunlit hills, cradling a gleaming golden pentacle coin carefully in both hands and studying it with quiet focus.",
    "minor_pentacles_12_knight": "Knight of Pentacles: A steady, dependable knight in soft cream-silver armor with tiny green leaf sprigs on the helmet sitting calmly atop a sturdy warm-brown draft horse beside freshly plowed golden fields, holding one golden pentacle coin securely in hand.",
    "minor_pentacles_13_queen": "Queen of Pentacles: A nurturing, abundant queen in a soft cream dress and muted terracotta-rose cloak seated on a stone throne draped in blooming roses and greenery, gently cradling a golden pentacle coin in her lap while a cute little brown rabbit peeks from the flowers at her feet.",
    "minor_pentacles_14_king": "King of Pentacles: A warm, prosperous king in a sage-green robe embroidered with tiny golden grape clusters seated comfortably on a stone throne carved with gentle bull motifs amidst lush vines and a sunlit pastel castle, holding a golden scepter and resting a golden pentacle coin on his knee.",
}


def load_all_cards() -> list[dict[str, Any]]:
    cards: list[dict[str, Any]] = []
    for filename in ("major_arcana.json", "minor_arcana.json"):
        with open(DATA_DIR / filename, "r", encoding="utf-8") as f:
            cards.extend(json.load(f))
    return cards


def build_prompt(card: dict[str, Any]) -> str:
    img_name = card["imageName"]
    scene = CUSTOM_VISUAL_PROMPTS.get(
        img_name,
        f"{card['nameEN']} ({card['nameZH']}): Faithful 1909 Rider-Waite Tarot illustration depicting {card['symbolism']}.",
    )
    return (
        f"{STYLE_BIBLE}\n\n"
        f"Create the tarot card illustration for:\n"
        f"{scene}\n\n"
        f"Match the EXACT warm cream paper color (#FAF8F2), thin espresso-brown rounded frame with four corner sparkles, "
        f"soft Morandi watercolor palette, and gentle ink line thickness of the attached reference card. "
        f"Remember: ZERO text, ZERO letters, ZERO Roman numerals anywhere in the image."
    )


def create_client(location: str) -> genai.Client:
    return genai.Client(
        vertexai=True,
        project=PROJECT_ID,
        location=location,
        http_options=types.HttpOptions(timeout=60_000),
    )


def generate_card_image(
    client: genai.Client,
    chain_idx: int,
    prompt: str,
    ref_image: Image.Image | None,
) -> tuple[bytes, genai.Client, int]:
    """呼叫 Vertex AI 繪圖模型；若該區域/模型回傳 404 或試用帳戶 403 限制，自動依 MODEL_CHAIN 切換至可用模型。"""
    contents: list[Any] = []
    if ref_image is not None:
        contents.append(ref_image)
    contents.append(prompt)

    config = types.GenerateContentConfig(
        response_modalities=["IMAGE"],
        image_config=types.ImageConfig(aspect_ratio="2:3"),
    )

    last_err: Exception | None = None
    total_attempts = 0
    while total_attempts < 16:
        total_attempts += 1
        active_location, active_model = MODEL_CHAIN[chain_idx]
        try:
            response = client.models.generate_content(
                model=active_model,
                contents=contents,
                config=config,
            )
            for part in response.parts or []:
                if part.inline_data and part.inline_data.data:
                    return part.inline_data.data, client, chain_idx
            raise RuntimeError("Vertex AI 回應成功但未包含圖片資料（inline_data 為空）")
        except Exception as e:
            last_err = e
            code = getattr(e, "code", None)
            if code in (403, 429, 500, 503) or isinstance(e, TimeoutError) or "timeout" in str(e).lower():
                chain_idx = (chain_idx + 1) % len(MODEL_CHAIN)
                next_loc, _ = MODEL_CHAIN[chain_idx]
                client = create_client(next_loc)
                wait_s = min(15, 5 + total_attempts * 2)
                print(f"[WARN] ({active_location} / {active_model}) {code or type(e).__name__}，等待 {wait_s} 秒後改由 {next_loc} 重試（第 {total_attempts}/16 次）...")
                time.sleep(wait_s)
                continue
            raise
    assert last_err is not None
    raise last_err


def save_as_jpeg(raw_bytes: bytes, dest_path: Path) -> tuple[int, int]:
    dest_path.parent.mkdir(parents=True, exist_ok=True)
    with Image.open(io.BytesIO(raw_bytes)) as img:
        rgb = img.convert("RGB")
        rgb.save(dest_path, format="JPEG", quality=92, optimize=True)
        return rgb.size


def write_imageset_contents_json(imageset_dir: Path, filename: str) -> None:
    contents = {
        "images": [{"filename": filename, "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1},
    }
    with open(imageset_dir / "Contents.json", "w", encoding="utf-8") as f:
        json.dump(contents, f, indent=2)
        f.write("\n")


def main() -> None:
    parser = argparse.ArgumentParser(description="Sala 78-Card Vertex AI (ADC) Tarot Generator")
    mode_group = parser.add_mutually_exclusive_group(required=True)
    mode_group.add_argument("--test", action="store_true", help="測試生成 2 張（愚者、魔術師）至 scripts/vertex_test_preview/")
    mode_group.add_argument("--all", action="store_true", help="斷點續傳批量生成全部缺少的塔羅牌至 Assets.xcassets/")
    parser.add_argument("--cards", nargs="*", help="指定特定 imageName 清單（可選）")
    parser.add_argument("--overwrite", action="store_true", help="強制覆蓋已存在檔案（預設跳過以節省額度）")
    args = parser.parse_args()

    all_cards = load_all_cards()
    print(f"已載入塔羅牌庫：{len(all_cards)} 張")

    ref_image: Image.Image | None = None
    if STYLE_REF_PATH.exists():
        ref_image = Image.open(STYLE_REF_PATH).convert("RGB")
        print(f"已載入風格鎖定基準圖：{STYLE_REF_PATH.name} ({ref_image.size[0]}x{ref_image.size[1]})")
    else:
        print("[WARN] 找不到基準圖 major_00_fool.jpg，將僅以文字 Style Bible 生成。")

    chain_idx = 0
    active_location, active_model = MODEL_CHAIN[chain_idx]
    client = create_client(active_location)
    print(f"已以本機 Google Cloud ADC 初始化 Vertex AI Client (project={PROJECT_ID}, location={active_location}, model={active_model})")

    if args.test:
        target_names = set(args.cards or ["major_00_fool", "major_01_magician"])
        targets = [c for c in all_cards if c["imageName"] in target_names]
        TEST_OUT_DIR.mkdir(parents=True, exist_ok=True)

        generated = 0
        for idx, card in enumerate(targets, 1):
            img_name = card["imageName"]
            out_path = TEST_OUT_DIR / f"{img_name}_vertex_test.jpg"
            if out_path.exists() and not args.overwrite:
                print(f"[SKIP] ({idx}/{len(targets)}) {img_name} 測試圖已存在：{out_path}")
                continue
            print(f"[GEN ] ({idx}/{len(targets)}) 正在生成 {card['nameZH']} ({img_name})...")
            raw_bytes, client, chain_idx = generate_card_image(
                client, chain_idx, build_prompt(card), ref_image
            )
            loc_used, model_used = MODEL_CHAIN[chain_idx]
            w, h = save_as_jpeg(raw_bytes, out_path)
            generated += 1
            print(f"[OK  ] 已儲存：{out_path} ({w}x{h}, location={loc_used}, model={model_used})")
            if idx < len(targets):
                time.sleep(REQUEST_INTERVAL_SEC)
        print(f"\n測試完成！共生成 {generated} 張（輸出目錄：{TEST_OUT_DIR}）")
        return

    # --all 斷點續傳模式：直接匯入 Assets.xcassets
    targets = all_cards
    if args.cards:
        wanted = set(args.cards)
        targets = [c for c in all_cards if c["imageName"] in wanted]

    skipped = 0
    generated = 0
    for idx, card in enumerate(targets, 1):
        img_name = card["imageName"]
        imageset_dir = ASSETS_DIR / f"{img_name}.imageset"
        out_path = imageset_dir / f"{img_name}.jpg"

        if out_path.exists() and not args.overwrite:
            skipped += 1
            continue

        print(f"[GEN ] ({idx}/{len(targets)}) 正在繪製 {card['nameZH']} ({img_name})...")
        raw_bytes, client, chain_idx = generate_card_image(
            client, chain_idx, build_prompt(card), ref_image
        )
        loc_used, model_used = MODEL_CHAIN[chain_idx]
        w, h = save_as_jpeg(raw_bytes, out_path)
        write_imageset_contents_json(imageset_dir, f"{img_name}.jpg")
        generated += 1
        print(f"[OK  ] ({skipped + generated}/{len(targets)}) 已匯入 {img_name}.imageset ({w}x{h}, location={loc_used}, model={model_used})")

        if idx < len(targets):
            time.sleep(REQUEST_INTERVAL_SEC)

    print(f"\n批量作業完成！本次新生成 {generated} 張、斷點跳過已存在 {skipped} 張（總計 {skipped + generated}/{len(targets)}）。")


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(f"\n[ERROR] 執行中斷：{exc}", file=sys.stderr)
        sys.exit(1)
