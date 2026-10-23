"""Print ScanCopyTemplates Arabic samples (mirrors Dart templates).

Run: python tools/print_scan_templates.py
"""

from __future__ import annotations

import re
import sys


def skin_label(skin: str) -> str:
    return {
        "oily": "دهنية",
        "dry": "جافة",
        "combination": "مختلطة",
        "normal": "عادية",
        "sensitive": "حساسة",
    }.get(skin, "عندك")


def classify_flag(name: str, reason: str) -> str:
    name_l = name.lower().strip()
    reason_l = reason.lower()
    blob = f"{name_l} {reason_l}"

    fragrance = (
        "parfum",
        "fragrance",
        "perfume",
        "aroma",
        "معطر",
        "عطر",
        "رائحة",
    )
    if any(k in blob for k in fragrance):
        return "fragrance"

    fatty = (
        "cetyl alcohol",
        "stearyl alcohol",
        "cetearyl alcohol",
        "behenyl alcohol",
        "lanolin alcohol",
        "myristyl alcohol",
    )
    if not any(k in name_l for k in fatty):
        drying_reason = ("يجفف", "مجفف", "dehydrat", "drying", "stripping")
        drying_name = (
            "alcohol denat",
            "ethanol",
            "isopropyl alcohol",
            "sd alcohol",
            "methanol",
            "sodium lauryl sulfate",
            "sodium laureth sulfate",
            "ammonium lauryl",
            "sls",
            "sles",
            "sulfate",
            "sulphate",
            "كبريتات",
        )
        if any(k in reason_l for k in drying_reason) or any(
            k in name_l for k in drying_name
        ):
            return "drying"
        if re.search(r"(^|[^a-z])alcohol([^a-z]|$)", name_l) or "كحول" in name_l:
            return "drying"

    comedogenic = (
        "isopropyl myristate",
        "isopropyl palmitate",
        "myristyl myristate",
        "coconut oil",
        "cocos nucifera",
        "cocoa butter",
        "theobroma",
        "mineral oil",
        "paraffinum",
        "laureth-4",
        "comedogenic",
        "pore-clog",
        "clog",
        "مسد",
        "يسد",
        "المسام",
        "مسام",
    )
    if any(k in blob for k in comedogenic):
        return "comedogenic"
    return "general"


def tip_safe(skin: str) -> str:
    s = skin_label(skin)
    return (
        f"لمسة لطيفة للبشرة ال{s}: بعد التنظيف، جرّبي ماء ورد أو جل ألوفيرا خفيف "
        f"— بلا ليمون أو خل أو صودا."
    )


def tip_caution(skin: str) -> str:
    s = skin_label(skin)
    return (
        f"للبشرة ال{s} دلوقتي: هدّي الحاجز بجل ألوفيرا أو كمادات شاي أخضر فاتر قصيرة، "
        f"وقللي الأحماض مؤقتًا."
    )


def tip_drying(skin: str) -> str:
    s = skin_label(skin)
    return (
        f"للبشرة ال{s} بعد مكوّن مجفف: رجّعي الترطيب والحاجز بجل ألوفيرا أو زيت جوجوبا خفيف، "
        f"وابتعدي عن غسول رغوي قوي كام يوم."
    )


def tip_fragrance(skin: str) -> str:
    s = skin_label(skin)
    return (
        f"للبشرة ال{s} بعد مكوّن معطر/مهيج: هدّي بجل ألوفيرا أو ماء ورد بلا عطر، "
        f"وتجنبي أي منتج بريحة إضافية كام يوم."
    )


def tip_comedogenic(skin: str) -> str:
    s = skin_label(skin)
    return (
        f"للبشرة ال{s} بعد مكوّن قد يسد المسام: نظّفي بلطف بغسول كريمي خفيف، "
        f"وكمادة شاي أخضر فاتر قصيرة — من غير فرك قوي."
    )


def natural_tip(skin: str, score: int, fits: bool, flags: list[tuple[str, str]]) -> str:
    is_safe = score >= 7 and fits and not flags
    if is_safe:
        return tip_safe(skin)
    if not flags:
        return tip_caution(skin)
    cat = classify_flag(flags[0][0], flags[0][1])
    return {
        "drying": tip_drying(skin),
        "fragrance": tip_fragrance(skin),
        "comedogenic": tip_comedogenic(skin),
    }.get(cat, tip_caution(skin))


def verdict_safe(score: int, skin: str) -> str:
    s = skin_label(skin)
    return (
        f"درجة الأمان {score}/10 — للبشرة ال{s} دي التركيبة مناسبة بشكل عام. "
        f"تقدري تكملي فيه مع روتينكِ، ولو حصل تهيج خففي الاستخدام."
    )


def verdict_mismatch(score: int, skin: str) -> str:
    s = skin_label(skin)
    return (
        f"درجة الأمان {score}/10 — التركيبة مش مثالية للبشرة ال{s}. "
        f"الأفضل تختاري بديل ألطف من اقتراحات سيلوريا تحت."
    )


def verdict_flags(score: int, skin: str, count: int, top: str) -> str:
    s = skin_label(skin)
    top = top.rstrip(".")
    flag = f" (أولها: {top})" if top.strip() else ""
    return (
        f"درجة الأمان {score}/10 — رصدنا {count} مكون(ات) مقلقة للبشرة ال{s}{flag}. "
        f"راجعى القائمة تحت قبل الشراء."
    )


def verdict_mismatch_and_flags(score: int, skin: str, count: int, top: str) -> str:
    s = skin_label(skin)
    top = top.rstrip(".")
    flag = f" وأبرزها {top}" if top.strip() else ""
    return (
        f"درجة الأمان {score}/10 — التركيبة مش متوافقة كويس مع البشرة ال{s}، "
        f"وفيه {count} مكون(ات) مقلقة{flag}. خدي بالك قبل الاستخدام."
    )


def pharmacist(score: int, skin: str, fits: bool, flags: list[tuple[str, str]]) -> str:
    n = len(flags)
    top = flags[0][0] if flags else ""
    is_safe = score >= 7 and fits and not flags
    if is_safe:
        return verdict_safe(score, skin)
    if not fits and n > 0:
        return verdict_mismatch_and_flags(score, skin, n, top)
    if not fits:
        return verdict_mismatch(score, skin)
    return verdict_flags(score, skin, n, top)


def alt_reason(key: str, skin: str) -> str:
    s = skin_label(skin)
    return {
        "best_overall": f"اختيار سيلوريا الأقوى لجودة احترافية مناسبة للبشرة ال{s}.",
        "best_value": f"توازن ذكي بين الجودة والسعر للبشرة ال{s}.",
        "best_budget": f"خيار موفر ولطيف ولسه فعّال لروتين البشرة ال{s}.",
    }.get(key, f"مقترح سيلوريا المناسب للبشرة ال{s}.")


CASES = [
    {
        "title": "1) سيروم فيتامين C — بشرة دهنية — آمن (score 9, fits, 0 flags)",
        "skin": "oily",
        "score": 9,
        "fits": True,
        "flags": [],
        "alts": [
            ("best_overall", "CeraVe PM Facial Moisturising Lotion", "CeraVe"),
            ("best_value", "La Roche-Posay Toleriane Sensitive", "La Roche-Posay"),
            ("best_budget", "The Ordinary Natural Moisturizing Factors", "The Ordinary"),
        ],
    },
    {
        "title": "2) تونر كحولي — بشرة جافة — غير مناسب + فلاج مجفف (score 4)",
        "skin": "dry",
        "score": 4,
        "fits": False,
        "flags": [
            ("Alcohol Denat.", "يجفف البشرة الجافة بشدة"),
            ("Fragrance", "قد يهيّج البشرة الجافة"),
        ],
        "alts": [
            ("best_overall", "Avene Tolerance Control Cream", "Avène"),
            ("best_value", "CeraVe Hydrating Cleanser", "CeraVe"),
            ("best_budget", "Simple Kind To Skin Moisturiser", "Simple"),
        ],
    },
    {
        "title": "3) كريم معطر — بشرة حساسة — فلاج معطر (score 6, fits)",
        "skin": "sensitive",
        "score": 6,
        "fits": True,
        "flags": [("Parfum", "مهيج شائع للبشرة الحساسة")],
        "alts": [
            ("best_overall", "La Roche-Posay Cicaplast Baume B5", "La Roche-Posay"),
            ("best_value", "Bioderma Sensibio Defensive", "Bioderma"),
            ("best_budget", "Isana Med Ultra Sensitive Cream", "Isana Med"),
        ],
    },
    {
        "title": "4) مقشر قوي — بشرة عادية — غير مناسب بدون فلاج (score 5)",
        "skin": "normal",
        "score": 5,
        "fits": False,
        "flags": [],
        "alts": [
            ("best_overall", "CeraVe Hydrating Cleanser", "CeraVe"),
            ("best_value", "Bioderma Sébium H2O", "Bioderma"),
            ("best_budget", "Simple Refreshing Facial Wash", "Simple"),
        ],
    },
]


def main() -> None:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass

    for c in CASES:
        flags = c["flags"]
        tip_cat = (
            "safe"
            if c["score"] >= 7 and c["fits"] and not flags
            else (classify_flag(flags[0][0], flags[0][1]) if flags else "mismatch_no_flag")
        )
        print("=" * 60)
        print(c["title"])
        print(f"tip_category={tip_cat}")
        print("=" * 60)
        print("\n--- قرار الصيدلانية ---")
        print(pharmacist(c["score"], c["skin"], c["fits"], flags))
        print("\n--- لمسة طبيعية ---")
        print(natural_tip(c["skin"], c["score"], c["fits"], flags))
        if flags:
            print("\n--- أسباب المكونات ---")
            for name, why in flags:
                print(f"{name}: {why}")
        print("\n--- أسباب البدائل ---")
        for key, name, brand in c["alts"]:
            print(f"[{key}] {brand} — {name}")
            print(f"  {alt_reason(key, c['skin'])}")
        print()


if __name__ == "__main__":
    main()
