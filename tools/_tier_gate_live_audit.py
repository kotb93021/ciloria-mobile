"""Live Free / VIP (promo) tier gate probes against production.
Standard requires DB/payment mutation — attempted separately if possible.
"""
from __future__ import annotations

import json
import sys
import uuid
from pathlib import Path

import httpx

BASE = "https://nadara-core-production.up.railway.app"
PWD = "AuditPass123!"
PROMO = "SERABETA3M"


def uid() -> str:
    return uuid.uuid4().hex[:10]


def dump(label, r):
    try:
        body = r.json()
    except Exception:
        body = r.text[:300]
    code = None
    if isinstance(body, dict):
        # Never print tokens in audit output.
        safe = {
            k: ("<redacted>" if "token" in k.lower() else v)
            for k, v in body.items()
        }
        detail = safe.get("detail")
        if isinstance(detail, dict):
            code = detail.get("code")
        elif isinstance(detail, str):
            code = detail[:80]
        text = json.dumps(safe, ensure_ascii=True)[:220]
    else:
        text = str(body)[:220]
    line = f"{label}|HTTP {r.status_code}|code={code}|body={text}"
    print(line.encode("ascii", "replace").decode("ascii"))
    return r.status_code, code, body


def register(client, email, name):
    r = client.post(
        f"{BASE}/register",
        json={"email": email, "password": PWD, "full_name": name},
        timeout=60,
    )
    dump(f"register {email}", r)
    if r.status_code not in (200, 201):
        raise SystemExit(f"register failed {r.status_code}")
    data = r.json()
    token = login(client, email)
    return token, data.get("user_id")


def login(client, email):
    r = client.post(
        f"{BASE}/login",
        json={"email": email, "password": PWD},
        timeout=30,
    )
    dump(f"login {email}", r)
    r.raise_for_status()
    return r.json()["access_token"]


def create_profile(client, token):
    r = client.post(
        f"{BASE}/profile",
        headers={"Authorization": f"Bearer {token}"},
        json={
            "skin_type": "combination",
            "sensitivity_level": "medium",
            "birth_date": "1995-05-15",
            "cycle_length": 28,
            "period_length": 5,
            "cycle_start_date": "2026-08-20",
        },
        timeout=30,
    )
    dump("create_profile", r)
    return r.status_code


def auth_h(token):
    return {"Authorization": f"Bearer {token}"}


def probe_gates(client, token, label):
    # tiny 1x1 jpeg
    jpeg = bytes(
        [
            0xFF,
            0xD8,
            0xFF,
            0xE0,
            0x00,
            0x10,
            0x4A,
            0x46,
            0x49,
            0x46,
            0x00,
            0x01,
            0x01,
            0x00,
            0x00,
            0x01,
            0x00,
            0x01,
            0x00,
            0x00,
            0xFF,
            0xDB,
            0x00,
            0x43,
            0x00,
            0x08,
            0x06,
            0x06,
            0x07,
            0x06,
            0x05,
            0x08,
            0x07,
            0x07,
            0x07,
            0x09,
            0x09,
            0x08,
            0x0A,
            0x0C,
            0x14,
            0x0D,
            0x0C,
            0x0B,
            0x0B,
            0x0C,
            0x19,
            0x12,
            0x13,
            0x0F,
            0x14,
            0x1D,
            0x1A,
            0x1F,
            0x1E,
            0x1D,
            0x1A,
            0x1C,
            0x1C,
            0x20,
            0x24,
            0x2E,
            0x27,
            0x20,
            0x22,
            0x2C,
            0x23,
            0x1C,
            0x1C,
            0x28,
            0x37,
            0x29,
            0x2C,
            0x30,
            0x31,
            0x34,
            0x34,
            0x34,
            0x1F,
            0x27,
            0x39,
            0x3D,
            0x38,
            0x32,
            0x3C,
            0x2E,
            0x33,
            0x34,
            0x32,
            0xFF,
            0xC0,
            0x00,
            0x0B,
            0x08,
            0x00,
            0x01,
            0x00,
            0x01,
            0x01,
            0x01,
            0x11,
            0x00,
            0xFF,
            0xC4,
            0x00,
            0x14,
            0x00,
            0x01,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0x00,
            0xFF,
            0xDA,
            0x00,
            0x08,
            0x01,
            0x01,
            0x00,
            0x00,
            0x3F,
            0x00,
            0x7F,
            0xFF,
            0xD9,
        ]
    )

    files = {"image": ("t.jpg", jpeg, "image/jpeg")}
    data = {"language": "ar"}

    print(f"--- probes {label} ---")
    r = client.get(
        f"{BASE}/insights/today",
        headers=auth_h(token),
        params={"language": "ar"},
        timeout=90,
    )
    dump(f"{label} daily_tip", r)

    r = client.post(
        f"{BASE}/routine/generate",
        headers=auth_h(token),
        json={"skin_concern": "hydration", "language": "ar"},
        timeout=90,
    )
    dump(f"{label} routine_generate", r)

    r = client.post(
        f"{BASE}/routine/from-products",
        headers=auth_h(token),
        json={"products": ["CeraVe Cleanser"], "language": "ar"},
        timeout=90,
    )
    dump(f"{label} routine_from_products", r)

    r = client.post(
        f"{BASE}/api/v1/face-scan/analyze",
        headers=auth_h(token),
        files=files,
        data=data,
        timeout=90,
    )
    dump(f"{label} face_scan", r)

    r = client.post(
        f"{BASE}/api/v1/conflicts/check",
        headers=auth_h(token),
        json={
            "products": [
                {"name": "A", "ingredients_text": "retinol, water"},
                {"name": "B", "ingredients_text": "salicylic acid, water"},
            ],
            "language": "ar",
        },
        timeout=60,
    )
    dump(f"{label} ingredient_conflict", r)

    r = client.post(
        f"{BASE}/api/v1/treatment-course/recommend",
        headers=auth_h(token),
        json={
            "overall_score": 4,
            "acne_score": 3,
            "pigmentation_score": 4,
            "radiance_score": 4,
            "summary": "test",
            "concerns": ["acne"],
            "language": "ar",
        },
        timeout=90,
    )
    dump(f"{label} treatment_course", r)

    r = client.post(
        f"{BASE}/scan/analyze",
        headers=auth_h(token),
        files=files,
        data=data,
        timeout=120,
    )
    dump(f"{label} product_scan", r)

    r = client.get(
        f"{BASE}/api/v1/payments/subscription-status",
        headers=auth_h(token),
        timeout=30,
    )
    dump(f"{label} subscription_status", r)


def main():
    stamp = uid()
    free_email = f"audit.free.{stamp}@example.com"
    vip_email = f"audit.vip.{stamp}@example.com"
    std_email = f"audit.std.{stamp}@example.com"

    with httpx.Client() as client:
        print("=== FREE ===")
        free_token, _ = register(client, free_email, "Audit Free")
        create_profile(client, free_token)
        probe_gates(client, free_token, "FREE")

        print("=== VIP via promo ===")
        vip_token, _ = register(client, vip_email, "Audit VIP")
        create_profile(client, vip_token)
        r = client.post(
            f"{BASE}/api/v1/promo/redeem",
            headers=auth_h(vip_token),
            json={"code": PROMO},
            timeout=30,
        )
        dump("promo_redeem", r)
        probe_gates(client, vip_token, "VIP")

        print("=== STANDARD account created (tier still free until DB/payment) ===")
        std_token, std_uid = register(client, std_email, "Audit Std")
        create_profile(client, std_token)
        print(f"STANDARD_USER_ID={std_uid}|email={std_email}|note=needs_tier_set")
        Path("_audit_std_ids.txt").write_text(
            f"{std_uid}\n{std_email}\n{std_token}\n", encoding="utf-8"
        )


if __name__ == "__main__":
    main()
