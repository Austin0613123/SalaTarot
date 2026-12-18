#!/usr/bin/env python3
"""
Sala (@sala_tarot) 會員、付費親算與每月點蠟燭儀式後端 API 伺服器 (v3)
- 零外部套件依賴（純 Python 3 標準函式庫 + SQLite）
- 支援：
  1. 會員註冊／登入（帳號唯一性 UNIQUE 約束、scrypt 密碼加密）
  2. 付費專屬塔羅親算（單牌 HK$38 / 三張牌陣 HK$228，交易編號 UNIQUE 防重複建單）
  3. 每月固定一次點蠟燭許願儀式（單月預約 HK$168 / 每月自動續訂 HK$138，支援預選主題與自訂主題）
  4. 店主 Sala 網頁管理後台（/admin）：自動顯示客人太陽／月亮／上升星座、78 張實抽牌選單、錄音與實拍照上傳、設定本月固定點燭日
  5. 音檔與照片獨立存於 uploads/ 並支援 HTTP Range 206 串流（iOS AVPlayer 原生流暢播放）
"""

from __future__ import annotations

import base64
import hashlib
import hmac
import json
import math
import mimetypes
import os
import re
import secrets
import sqlite3
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any
from urllib.parse import parse_qs, urlparse

from legal_pages import render_privacy_html, render_support_html, render_terms_html

HOST = os.environ.get("HOST", "0.0.0.0")
PORT = int(os.environ.get("PORT", "8787"))
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(BASE_DIR)
DATA_DIR = os.environ.get("SALA_DATA_DIR", BASE_DIR)
os.makedirs(DATA_DIR, exist_ok=True)
DB_PATH = os.environ.get("DB_PATH", os.path.join(DATA_DIR, "sala_users.db"))
UPLOAD_AUDIO_DIR = os.path.join(DATA_DIR, "uploads", "audio")
UPLOAD_PHOTO_DIR = os.path.join(DATA_DIR, "uploads", "photos")
ADMIN_HTML_PATH = os.path.join(BASE_DIR, "admin.html")
ADMIN_PASSWORD = os.environ.get("SALA_ADMIN_PASSWORD", "sala2026")
SUPPORT_EMAIL = os.environ.get("SALA_SUPPORT_EMAIL", "austin0613123@gmail.com")

os.makedirs(UPLOAD_AUDIO_DIR, exist_ok=True)
os.makedirs(UPLOAD_PHOTO_DIR, exist_ok=True)

USERNAME_PATTERN = re.compile(r"^[A-Za-z0-9._-]{3,24}$")
SAFE_FILENAME_PATTERN = re.compile(r"^[A-Za-z0-9._-]+$")
VALID_REGIONS = {"澳門 / 香港", "台灣", "中國大陸", "馬來西亞 / 新加坡"}
REGION_COORDS = {
    "澳門 / 香港": (22.20, 113.55),
    "台灣": (25.03, 121.56),
    "中國大陸": (31.23, 121.47),
    "馬來西亞 / 新加坡": (3.14, 101.69),
}
ZODIAC_SIGNS = [
    "牡羊座", "金牛座", "雙子座", "巨蟹座", "獅子座", "處女座",
    "天秤座", "天蠍座", "射手座", "摩羯座", "水瓶座", "雙魚座",
]
VALID_AUDIO_EXTS = {"m4a", "mp4", "mp3", "wav", "aac", "webm"}
VALID_PHOTO_EXTS = {"jpg", "jpeg", "png", "webp", "heic"}


def utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def norm360(deg: float) -> float:
    return deg % 360.0


def compute_zodiac_summary(
    birth_date_str: str,
    has_exact_time: bool,
    birth_hour: int,
    birth_minute: int,
    birth_region: str,
) -> str:
    """精簡天文黃經公式：在店主後台自動顯示客人的太陽／月亮／上升星座。"""
    try:
        y, m, d = [int(x) for x in birth_date_str.split("-")]
    except Exception:
        return ""
    h = birth_hour if has_exact_time else 12
    mi = birth_minute if has_exact_time else 0
    # 轉為 UTC（預設 UTC+8）
    ut_hours = h + mi / 60.0 - 8.0
    if m <= 2:
        y -= 1
        m += 12
    a = y // 100
    b = 2 - a + a // 4
    jd = int(365.25 * (y + 4716)) + int(30.6001 * (m + 1)) + d + ut_hours / 24.0 + b - 1524.5
    d2000 = jd - 2451545.0

    # 太陽黃經
    g = math.radians(norm360(357.529 + 0.98560028 * d2000))
    q = norm360(280.459 + 0.98564736 * d2000)
    sun_lon = norm360(q + 1.915 * math.sin(g) + 0.020 * math.sin(2 * g))

    # 月亮黃經（主要週期項）
    l0 = norm360(218.316 + 13.176396 * d2000)
    mm = math.radians(norm360(134.963 + 13.064993 * d2000))
    d_ang = math.radians(norm360(297.850 + 12.190749 * d2000))
    moon_lon = norm360(
        l0
        + 6.289 * math.sin(mm)
        + 1.274 * math.sin(2 * d_ang - mm)
        + 0.658 * math.sin(2 * d_ang)
        + 0.214 * math.sin(2 * mm)
        - 0.186 * math.sin(g)
    )

    sun_sign = ZODIAC_SIGNS[int(sun_lon // 30) % 12]
    moon_sign = ZODIAC_SIGNS[int(moon_lon // 30) % 12]

    if has_exact_time:
        lat_deg, lon_deg = REGION_COORDS.get(birth_region, (22.20, 113.55))
        gmst = norm360(280.46061837 + 360.98564736629 * d2000)
        lst = math.radians(norm360(gmst + lon_deg))
        eps = math.radians(23.4393 - 3.563e-7 * d2000)
        lat = math.radians(lat_deg)
        asc = math.degrees(
            math.atan2(
                math.cos(lst),
                -(math.sin(lst) * math.cos(eps) + math.tan(lat) * math.sin(eps)),
            )
        )
        asc_sign = ZODIAC_SIGNS[int(norm360(asc) // 30) % 12]
        return f"太陽{sun_sign}・月亮{moon_sign}・上升{asc_sign}"

    return f"太陽{sun_sign}・月亮{moon_sign}"


def get_db() -> sqlite3.Connection:
    conn = sqlite3.connect(DB_PATH, timeout=10.0)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def init_db() -> None:
    with get_db() as conn:
        conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                username TEXT NOT NULL,
                username_lower TEXT NOT NULL UNIQUE,
                password_salt TEXT NOT NULL,
                password_hash TEXT NOT NULL,
                name TEXT NOT NULL,
                birth_date TEXT NOT NULL,
                has_exact_birth_time INTEGER NOT NULL DEFAULT 0,
                birth_hour INTEGER NOT NULL DEFAULT 12,
                birth_minute INTEGER NOT NULL DEFAULT 0,
                birth_region TEXT NOT NULL DEFAULT '澳門 / 香港',
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS sessions (
                token TEXT PRIMARY KEY,
                user_id INTEGER NOT NULL,
                created_at TEXT NOT NULL,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS admin_sessions (
                token TEXT PRIMARY KEY,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS consultations (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id INTEGER NOT NULL,
                transaction_id TEXT NOT NULL UNIQUE,
                product_id TEXT NOT NULL,
                plan_title TEXT NOT NULL,
                price_display TEXT NOT NULL,
                card_count INTEGER NOT NULL DEFAULT 1,
                question TEXT NOT NULL,
                background_note TEXT NOT NULL DEFAULT '',
                status TEXT NOT NULL DEFAULT 'pending',
                drawn_cards_json TEXT NOT NULL DEFAULT '[]',
                sala_reply TEXT NOT NULL DEFAULT '',
                audio_filename TEXT,
                photo_filename TEXT,
                created_at TEXT NOT NULL,
                answered_at TEXT,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS candle_settings (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                next_ritual_date TEXT NOT NULL,
                ritual_title TEXT NOT NULL,
                ritual_note TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS candle_orders (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id INTEGER NOT NULL,
                transaction_id TEXT NOT NULL UNIQUE,
                product_id TEXT NOT NULL,
                plan_type TEXT NOT NULL DEFAULT 'single',
                plan_title TEXT NOT NULL,
                price_display TEXT NOT NULL,
                theme TEXT NOT NULL,
                custom_theme TEXT NOT NULL DEFAULT '',
                wish_text TEXT NOT NULL,
                ritual_date TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'pending',
                sala_note TEXT NOT NULL DEFAULT '',
                audio_filename TEXT,
                photo_filename TEXT,
                created_at TEXT NOT NULL,
                completed_at TEXT,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            );
            """
        )
        # 預設本月固定點蠟燭日期設定（店主 Sala 可隨時在 /admin 更新）
        existing_settings = conn.execute("SELECT 1 FROM candle_settings WHERE id = 1").fetchone()
        if not existing_settings:
            conn.execute(
                """
                INSERT INTO candle_settings (id, next_ritual_date, ritual_title, ritual_note, updated_at)
                VALUES (1, ?, ?, ?, ?)
                """,
                (
                    "每月 25 日 21:00",
                    "Sala 每月固定許願點蠟燭儀式",
                    "每月固定舉行一次集體許願點燭儀式。點燃後 Sala 會在 App 附上你的專屬蠟燭實拍照與燭光能量解讀。",
                    utc_now_iso(),
                ),
            )


def load_deck_catalog() -> list[dict[str, Any]]:
    candidate_dirs = [
        os.path.join(PROJECT_ROOT, "RiderWaiteTarot", "Data"),
        os.path.join(BASE_DIR, "data"),
    ]
    data_dir = next((d for d in candidate_dirs if os.path.isdir(d)), candidate_dirs[0])
    catalog: list[dict[str, Any]] = []
    for fn in ("major_arcana.json", "minor_arcana.json"):
        path = os.path.join(data_dir, fn)
        if os.path.exists(path):
            with open(path, "r", encoding="utf-8") as f:
                items = json.load(f)
                for c in items:
                    catalog.append(
                        {
                            "id": c["id"],
                            "nameZH": c["nameZH"],
                            "nameEN": c["nameEN"],
                            "romanNumeral": c["romanNumeral"],
                            "arcana": c["arcana"],
                            "suit": c["suit"],
                        }
                    )
    return catalog


DECK_CATALOG = load_deck_catalog()


def hash_password(password: str, salt_hex: str | None = None) -> tuple[str, str]:
    salt = bytes.fromhex(salt_hex) if salt_hex else secrets.token_bytes(16)
    derived = hashlib.scrypt(password.encode("utf-8"), salt=salt, n=16384, r=8, p=1, dklen=32)
    return salt.hex(), derived.hex()


def verify_password(password: str, salt_hex: str, expected_hash_hex: str) -> bool:
    _, computed = hash_password(password, salt_hex)
    return hmac.compare_digest(computed, expected_hash_hex)


def row_to_user_dto(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "id": row["id"],
        "username": row["username"],
        "name": row["name"],
        "birthDate": row["birth_date"],
        "hasExactBirthTime": bool(row["has_exact_birth_time"]),
        "birthHour": row["birth_hour"],
        "birthMinute": row["birth_minute"],
        "birthRegion": row["birth_region"],
        "createdAt": row["created_at"],
        "updatedAt": row["updated_at"],
    }


def admin_user_embed(row: sqlite3.Row) -> dict[str, Any]:
    has_time = bool(row["has_exact_birth_time"])
    return {
        "username": row["username"],
        "name": row["name"],
        "birthDate": row["birth_date"],
        "hasExactBirthTime": has_time,
        "birthHour": row["birth_hour"],
        "birthMinute": row["birth_minute"],
        "birthRegion": row["birth_region"],
        "zodiacSummary": compute_zodiac_summary(
            row["birth_date"],
            has_time,
            row["birth_hour"],
            row["birth_minute"],
            row["birth_region"],
        ),
    }


def row_to_consultation_dto(row: sqlite3.Row, include_user: bool = False) -> dict[str, Any]:
    try:
        drawn_cards = json.loads(row["drawn_cards_json"] or "[]")
    except Exception:
        drawn_cards = []
    dto: dict[str, Any] = {
        "id": row["id"],
        "transactionId": row["transaction_id"],
        "productId": row["product_id"],
        "planTitle": row["plan_title"],
        "priceDisplay": row["price_display"],
        "cardCount": row["card_count"],
        "question": row["question"],
        "backgroundNote": row["background_note"],
        "status": row["status"],
        "drawnCards": drawn_cards,
        "salaReply": row["sala_reply"],
        "audioPath": f"/media/audio/{row['audio_filename']}" if row["audio_filename"] else None,
        "photoPath": f"/media/photos/{row['photo_filename']}" if row["photo_filename"] else None,
        "createdAt": row["created_at"],
        "answeredAt": row["answered_at"],
    }
    if include_user:
        dto["user"] = admin_user_embed(row)
    return dto


def row_to_candle_dto(row: sqlite3.Row, include_user: bool = False) -> dict[str, Any]:
    dto: dict[str, Any] = {
        "id": row["id"],
        "transactionId": row["transaction_id"],
        "productId": row["product_id"],
        "planType": row["plan_type"],
        "planTitle": row["plan_title"],
        "priceDisplay": row["price_display"],
        "theme": row["theme"],
        "customTheme": row["custom_theme"],
        "wishText": row["wish_text"],
        "ritualDate": row["ritual_date"],
        "status": row["status"],
        "salaNote": row["sala_note"],
        "audioPath": f"/media/audio/{row['audio_filename']}" if row["audio_filename"] else None,
        "photoPath": f"/media/photos/{row['photo_filename']}" if row["photo_filename"] else None,
        "createdAt": row["created_at"],
        "completedAt": row["completed_at"],
    }
    if include_user:
        dto["user"] = admin_user_embed(row)
    return dto


def row_to_candle_settings_dto(row: sqlite3.Row) -> dict[str, Any]:
    return {
        "nextRitualDate": row["next_ritual_date"],
        "ritualTitle": row["ritual_title"],
        "ritualNote": row["ritual_note"],
        "updatedAt": row["updated_at"],
    }


def create_session(conn: sqlite3.Connection, user_id: int) -> str:
    token = secrets.token_urlsafe(32)
    conn.execute(
        "INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)",
        (token, user_id, utc_now_iso()),
    )
    return token


class SalaAPIHandler(BaseHTTPRequestHandler):
    server_version = "SalaTarotAPI/3.0"

    def log_message(self, format: str, *args: Any) -> None:
        print(f"[{datetime.now().strftime('%H:%M:%S')}] {self.address_string()} - {format % args}")

    def send_cors_headers(self) -> None:
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization, X-Admin-Token")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")

    def send_json(self, status: int, payload: dict[str, Any]) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_cors_headers()
        self.end_headers()
        self.wfile.write(body)

    def send_html(self, status: int, html: str) -> None:
        body = html.encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def serve_media_file(self, folder: str, filename: str) -> None:
        if not SAFE_FILENAME_PATTERN.match(filename):
            self.send_json(400, {"error": "無效檔名"})
            return
        file_path = os.path.join(folder, filename)
        if not os.path.isfile(file_path):
            self.send_json(404, {"error": "找不到檔案"})
            return

        file_size = os.path.getsize(file_path)
        ext = os.path.splitext(filename)[1].lower()
        content_type_map = {
            ".m4a": "audio/mp4",
            ".mp4": "audio/mp4",
            ".aac": "audio/aac",
            ".mp3": "audio/mpeg",
            ".wav": "audio/wav",
            ".webm": "audio/webm",
            ".jpg": "image/jpeg",
            ".jpeg": "image/jpeg",
            ".png": "image/png",
            ".webp": "image/webp",
            ".heic": "image/heic",
        }
        content_type = content_type_map.get(ext) or mimetypes.guess_type(file_path)[0] or "application/octet-stream"

        range_header = self.headers.get("Range")
        if range_header and range_header.startswith("bytes="):
            try:
                byte_range = range_header.replace("bytes=", "").split(",")[0].strip()
                start_str, end_str = byte_range.split("-")
                start = int(start_str) if start_str else 0
                end = int(end_str) if end_str else file_size - 1
                start = max(0, min(start, file_size - 1))
                end = max(start, min(end, file_size - 1))
                length = end - start + 1

                self.send_response(206)
                self.send_header("Content-Type", content_type)
                self.send_header("Accept-Ranges", "bytes")
                self.send_header("Content-Range", f"bytes {start}-{end}/{file_size}")
                self.send_header("Content-Length", str(length))
                self.send_cors_headers()
                self.end_headers()

                with open(file_path, "rb") as f:
                    f.seek(start)
                    remaining = length
                    while remaining > 0:
                        chunk = f.read(min(65536, remaining))
                        if not chunk:
                            break
                        self.wfile.write(chunk)
                        remaining -= len(chunk)
                return
            except Exception:
                pass

        self.send_response(200)
        self.send_header("Content-Type", content_type)
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(file_size))
        self.send_cors_headers()
        self.end_headers()
        with open(file_path, "rb") as f:
            while True:
                chunk = f.read(65536)
                if not chunk:
                    break
                self.wfile.write(chunk)

    def read_json_body(self, max_bytes: int = 25 * 1024 * 1024) -> dict[str, Any] | None:
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            self.send_json(400, {"error": "無效的請求長度"})
            return None
        if length <= 0 or length > max_bytes:
            self.send_json(400, {"error": "請求內容不可為空或超過大小限制"})
            return None
        try:
            raw = self.rfile.read(length)
            data = json.loads(raw.decode("utf-8"))
            if not isinstance(data, dict):
                self.send_json(400, {"error": "JSON 格式必須為物件"})
                return None
            return data
        except Exception:
            self.send_json(400, {"error": "JSON 解析失敗"})
            return None

    def extract_bearer_token(self) -> str | None:
        auth = self.headers.get("Authorization", "")
        if auth.startswith("Bearer "):
            return auth[7:].strip()
        return None

    def get_authenticated_user(self, conn: sqlite3.Connection) -> sqlite3.Row | None:
        token = self.extract_bearer_token()
        if not token:
            return None
        return conn.execute(
            """
            SELECT u.* FROM users u
            JOIN sessions s ON s.user_id = u.id
            WHERE s.token = ?
            """,
            (token,),
        ).fetchone()

    def is_valid_admin(self, conn: sqlite3.Connection) -> bool:
        token = self.headers.get("X-Admin-Token", "").strip()
        if not token:
            return False
        row = conn.execute("SELECT 1 FROM admin_sessions WHERE token = ?", (token,)).fetchone()
        return row is not None

    def do_OPTIONS(self) -> None:
        self.send_json(200, {"ok": True})

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path

        if path == "/health":
            self.send_json(200, {"status": "ok", "service": "Sala Backend v3"})
            return

        if path in ("/privacy", "/privacy/"):
            self.send_html(200, render_privacy_html(SUPPORT_EMAIL))
            return

        if path in ("/terms", "/terms/"):
            self.send_html(200, render_terms_html(SUPPORT_EMAIL))
            return

        if path in ("/support", "/support/", "/"):
            self.send_html(200, render_support_html(SUPPORT_EMAIL))
            return

        if path in ("/admin", "/admin/"):
            if os.path.exists(ADMIN_HTML_PATH):
                with open(ADMIN_HTML_PATH, "r", encoding="utf-8") as f:
                    self.send_html(200, f.read())
            else:
                self.send_html(404, "<h1>Admin page not found</h1>")
            return

        if path.startswith("/media/audio/"):
            self.serve_media_file(UPLOAD_AUDIO_DIR, path[len("/media/audio/"):])
            return

        if path.startswith("/media/photos/"):
            self.serve_media_file(UPLOAD_PHOTO_DIR, path[len("/media/photos/"):])
            return

        if path == "/api/auth/check-username":
            params = parse_qs(parsed.query)
            username = (params.get("username") or [""])[0].strip()
            if not USERNAME_PATTERN.match(username):
                self.send_json(200, {"available": False, "message": "帳號需為 3–24 位英數字或 . _ -"})
                return
            with get_db() as conn:
                exists = conn.execute(
                    "SELECT 1 FROM users WHERE username_lower = ?",
                    (username.lower(),),
                ).fetchone()
            if exists:
                self.send_json(200, {"available": False, "message": "此帳號已被註冊，請換一個帳號"})
            else:
                self.send_json(200, {"available": True, "message": "此帳號可以使用"})
            return

        if path == "/api/profile":
            with get_db() as conn:
                user = self.get_authenticated_user(conn)
                if not user:
                    self.send_json(401, {"error": "登入狀態已失效，請重新登入"})
                    return
                self.send_json(200, {"user": row_to_user_dto(user)})
            return

        if path == "/api/consultations":
            with get_db() as conn:
                user = self.get_authenticated_user(conn)
                if not user:
                    self.send_json(401, {"error": "請先登入會員帳號"})
                    return
                rows = conn.execute(
                    "SELECT * FROM consultations WHERE user_id = ? ORDER BY id DESC",
                    (user["id"],),
                ).fetchall()
                self.send_json(200, {"consultations": [row_to_consultation_dto(r) for r in rows]})
            return

        if path == "/api/candles/settings":
            with get_db() as conn:
                row = conn.execute("SELECT * FROM candle_settings WHERE id = 1").fetchone()
                self.send_json(200, {"settings": row_to_candle_settings_dto(row)})
            return

        if path == "/api/candles":
            with get_db() as conn:
                user = self.get_authenticated_user(conn)
                if not user:
                    self.send_json(401, {"error": "請先登入會員帳號"})
                    return
                rows = conn.execute(
                    "SELECT * FROM candle_orders WHERE user_id = ? ORDER BY id DESC",
                    (user["id"],),
                ).fetchall()
                self.send_json(200, {"candles": [row_to_candle_dto(r) for r in rows]})
            return

        if path == "/api/admin/deck":
            with get_db() as conn:
                if not self.is_valid_admin(conn):
                    self.send_json(401, {"error": "請先登入店主後台"})
                    return
            self.send_json(200, {"cards": DECK_CATALOG})
            return

        if path == "/api/admin/consultations":
            with get_db() as conn:
                if not self.is_valid_admin(conn):
                    self.send_json(401, {"error": "請先登入店主後台"})
                    return
                rows = conn.execute(
                    """
                    SELECT c.*, u.username, u.name, u.birth_date, u.has_exact_birth_time,
                           u.birth_hour, u.birth_minute, u.birth_region
                    FROM consultations c
                    JOIN users u ON u.id = c.user_id
                    ORDER BY CASE WHEN c.status = 'pending' THEN 0 ELSE 1 END, c.id DESC
                    """
                ).fetchall()
                self.send_json(
                    200,
                    {"consultations": [row_to_consultation_dto(r, include_user=True) for r in rows]},
                )
            return

        if path == "/api/admin/candles":
            with get_db() as conn:
                if not self.is_valid_admin(conn):
                    self.send_json(401, {"error": "請先登入店主後台"})
                    return
                settings_row = conn.execute("SELECT * FROM candle_settings WHERE id = 1").fetchone()
                rows = conn.execute(
                    """
                    SELECT c.*, u.username, u.name, u.birth_date, u.has_exact_birth_time,
                           u.birth_hour, u.birth_minute, u.birth_region
                    FROM candle_orders c
                    JOIN users u ON u.id = c.user_id
                    ORDER BY CASE WHEN c.status = 'pending' THEN 0 ELSE 1 END, c.id DESC
                    """
                ).fetchall()
                self.send_json(
                    200,
                    {
                        "settings": row_to_candle_settings_dto(settings_row),
                        "candles": [row_to_candle_dto(r, include_user=True) for r in rows],
                    },
                )
            return

        self.send_json(404, {"error": "找不到路徑"})

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path

        if path == "/api/auth/register":
            self.handle_register()
            return
        if path == "/api/auth/login":
            self.handle_login()
            return
        if path == "/api/auth/logout":
            token = self.extract_bearer_token()
            if token:
                with get_db() as conn:
                    conn.execute("DELETE FROM sessions WHERE token = ?", (token,))
            self.send_json(200, {"ok": True})
            return
        if path == "/api/account/delete":
            self.handle_delete_account()
            return
        if path == "/api/consultations":
            self.handle_create_consultation()
            return
        if path == "/api/candles":
            self.handle_create_candle()
            return
        if path == "/api/admin/login":
            self.handle_admin_login()
            return

        m = re.match(r"^/api/admin/consultations/(\d+)/reply$", path)
        if m:
            self.handle_admin_reply(int(m.group(1)))
            return

        m_candle = re.match(r"^/api/admin/candles/(\d+)/complete$", path)
        if m_candle:
            self.handle_admin_complete_candle(int(m_candle.group(1)))
            return

        self.send_json(404, {"error": "找不到路徑"})

    def do_PUT(self) -> None:
        path = urlparse(self.path).path
        if path == "/api/profile":
            self.handle_update_profile()
            return
        if path == "/api/admin/candles/settings":
            self.handle_admin_update_candle_settings()
            return
        self.send_json(404, {"error": "找不到路徑"})

    def do_DELETE(self) -> None:
        path = urlparse(self.path).path
        if path == "/api/account":
            self.handle_delete_account()
            return
        self.send_json(404, {"error": "找不到路徑"})

    def handle_delete_account(self) -> None:
        with get_db() as conn:
            user = self.get_authenticated_user(conn)
            if not user:
                self.send_json(401, {"error": "登入狀態已失效，請重新登入"})
                return
            user_id = int(user["id"])

            # 收集該使用者相關的媒體檔案以便一併清除
            audio_files: list[str] = []
            photo_files: list[str] = []
            for table in ("consultations", "candle_orders"):
                rows = conn.execute(
                    f"SELECT audio_filename, photo_filename FROM {table} WHERE user_id = ?",
                    (user_id,),
                ).fetchall()
                for r in rows:
                    if r["audio_filename"]:
                        audio_files.append(r["audio_filename"])
                    if r["photo_filename"]:
                        photo_files.append(r["photo_filename"])

            conn.execute("DELETE FROM sessions WHERE user_id = ?", (user_id,))
            conn.execute("DELETE FROM consultations WHERE user_id = ?", (user_id,))
            conn.execute("DELETE FROM candle_orders WHERE user_id = ?", (user_id,))
            conn.execute("DELETE FROM users WHERE id = ?", (user_id,))

        for fn in audio_files:
            if SAFE_FILENAME_PATTERN.match(fn):
                try:
                    os.remove(os.path.join(UPLOAD_AUDIO_DIR, fn))
                except OSError:
                    pass
        for fn in photo_files:
            if SAFE_FILENAME_PATTERN.match(fn):
                try:
                    os.remove(os.path.join(UPLOAD_PHOTO_DIR, fn))
                except OSError:
                    pass

        self.send_json(200, {"ok": True, "message": "帳號與所有個人資料已永久刪除"})

    def handle_register(self) -> None:
        data = self.read_json_body(max_bytes=65536)
        if data is None:
            return

        username = str(data.get("username", "")).strip()
        password = str(data.get("password", ""))
        name = str(data.get("name", "")).strip()
        birth_date = str(data.get("birthDate", "")).strip()
        has_exact_time = bool(data.get("hasExactBirthTime", False))
        birth_hour = int(data.get("birthHour", 12))
        birth_minute = int(data.get("birthMinute", 0))
        birth_region = str(data.get("birthRegion", "澳門 / 香港")).strip()

        if not USERNAME_PATTERN.match(username):
            self.send_json(400, {"error": "帳號須為 3–24 位英數字（可含 . _ -）"})
            return
        if len(password) < 6:
            self.send_json(400, {"error": "密碼長度至少需要 6 個字元"})
            return
        if not name:
            self.send_json(400, {"error": "請輸入你的名字或暱稱"})
            return
        if not re.match(r"^\d{4}-\d{2}-\d{2}$", birth_date):
            self.send_json(400, {"error": "出生日期格式須為 YYYY-MM-DD"})
            return
        if birth_region not in VALID_REGIONS:
            birth_region = "澳門 / 香港"

        salt_hex, hash_hex = hash_password(password)
        now = utc_now_iso()

        try:
            with get_db() as conn:
                cursor = conn.execute(
                    """
                    INSERT INTO users (
                        username, username_lower, password_salt, password_hash,
                        name, birth_date, has_exact_birth_time, birth_hour, birth_minute,
                        birth_region, created_at, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        username,
                        username.lower(),
                        salt_hex,
                        hash_hex,
                        name,
                        birth_date,
                        1 if has_exact_time else 0,
                        birth_hour,
                        birth_minute,
                        birth_region,
                        now,
                        now,
                    ),
                )
                user_id = cursor.lastrowid
                assert user_id is not None
                token = create_session(conn, user_id)
                user_row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
        except sqlite3.IntegrityError:
            self.send_json(409, {"error": "此帳號已被其他人註冊，請換一個帳號喔"})
            return

        self.send_json(201, {"token": token, "user": row_to_user_dto(user_row)})

    def handle_login(self) -> None:
        data = self.read_json_body(max_bytes=65536)
        if data is None:
            return
        username = str(data.get("username", "")).strip()
        password = str(data.get("password", ""))
        if not username or not password:
            self.send_json(400, {"error": "請輸入帳號與密碼"})
            return

        with get_db() as conn:
            user = conn.execute(
                "SELECT * FROM users WHERE username_lower = ?",
                (username.lower(),),
            ).fetchone()
            if not user or not verify_password(password, user["password_salt"], user["password_hash"]):
                self.send_json(401, {"error": "帳號或密碼不正確，請再確認一次"})
                return
            token = create_session(conn, user["id"])
            self.send_json(200, {"token": token, "user": row_to_user_dto(user)})

    def handle_update_profile(self) -> None:
        data = self.read_json_body(max_bytes=65536)
        if data is None:
            return
        with get_db() as conn:
            user = self.get_authenticated_user(conn)
            if not user:
                self.send_json(401, {"error": "登入狀態已失效，請重新登入"})
                return

            name = str(data.get("name", user["name"])).strip()
            birth_date = str(data.get("birthDate", user["birth_date"])).strip()
            has_exact_time = bool(data.get("hasExactBirthTime", bool(user["has_exact_birth_time"])))
            birth_hour = int(data.get("birthHour", user["birth_hour"]))
            birth_minute = int(data.get("birthMinute", user["birth_minute"]))
            birth_region = str(data.get("birthRegion", user["birth_region"])).strip()

            if not name:
                self.send_json(400, {"error": "名字不可為空"})
                return
            if not re.match(r"^\d{4}-\d{2}-\d{2}$", birth_date):
                self.send_json(400, {"error": "出生日期格式須為 YYYY-MM-DD"})
                return
            if birth_region not in VALID_REGIONS:
                birth_region = "澳門 / 香港"

            conn.execute(
                """
                UPDATE users
                SET name = ?, birth_date = ?, has_exact_birth_time = ?,
                    birth_hour = ?, birth_minute = ?, birth_region = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    name,
                    birth_date,
                    1 if has_exact_time else 0,
                    birth_hour,
                    birth_minute,
                    birth_region,
                    utc_now_iso(),
                    user["id"],
                ),
            )
            updated = conn.execute("SELECT * FROM users WHERE id = ?", (user["id"],)).fetchone()
            self.send_json(200, {"user": row_to_user_dto(updated)})

    def handle_create_consultation(self) -> None:
        data = self.read_json_body(max_bytes=128 * 1024)
        if data is None:
            return

        with get_db() as conn:
            user = self.get_authenticated_user(conn)
            if not user:
                self.send_json(401, {"error": "請先登入會員帳號"})
                return

            tx_id = str(data.get("transactionId", "")).strip()
            product_id = str(data.get("productId", "")).strip()
            plan_title = str(data.get("planTitle", "")).strip()
            price_display = str(data.get("priceDisplay", "")).strip()
            card_count = int(data.get("cardCount", 1))
            question = str(data.get("question", "")).strip()
            background_note = str(data.get("backgroundNote", "")).strip()

            if not tx_id or not product_id or not plan_title:
                self.send_json(400, {"error": "缺少 Apple 交易資訊"})
                return
            if not question:
                self.send_json(400, {"error": "請輸入你想請 Sala 解答的問題"})
                return

            existing = conn.execute(
                "SELECT * FROM consultations WHERE transaction_id = ?",
                (tx_id,),
            ).fetchone()
            if existing:
                self.send_json(200, {"consultation": row_to_consultation_dto(existing)})
                return

            now = utc_now_iso()
            cursor = conn.execute(
                """
                INSERT INTO consultations (
                    user_id, transaction_id, product_id, plan_title, price_display,
                    card_count, question, background_note, status, created_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?)
                """,
                (
                    user["id"],
                    tx_id,
                    product_id,
                    plan_title,
                    price_display,
                    card_count,
                    question,
                    background_note,
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM consultations WHERE id = ?", (cursor.lastrowid,)).fetchone()
            self.send_json(201, {"consultation": row_to_consultation_dto(row)})

    def handle_create_candle(self) -> None:
        data = self.read_json_body(max_bytes=128 * 1024)
        if data is None:
            return

        with get_db() as conn:
            user = self.get_authenticated_user(conn)
            if not user:
                self.send_json(401, {"error": "請先登入會員帳號"})
                return

            tx_id = str(data.get("transactionId", "")).strip()
            product_id = str(data.get("productId", "")).strip()
            plan_type = str(data.get("planType", "single")).strip()
            plan_title = str(data.get("planTitle", "")).strip()
            price_display = str(data.get("priceDisplay", "")).strip()
            theme = str(data.get("theme", "")).strip()
            custom_theme = str(data.get("customTheme", "")).strip()
            wish_text = str(data.get("wishText", "")).strip()

            if not tx_id or not product_id or not plan_title:
                self.send_json(400, {"error": "缺少 Apple 交易資訊"})
                return
            if not theme:
                self.send_json(400, {"error": "請選擇蠟燭主題"})
                return
            if theme == "其他" and not custom_theme:
                self.send_json(400, {"error": "選擇「其他」時請填寫自訂許願主題"})
                return
            if not wish_text:
                self.send_json(400, {"error": "請寫下你的本月願望內容"})
                return

            existing = conn.execute(
                "SELECT * FROM candle_orders WHERE transaction_id = ?",
                (tx_id,),
            ).fetchone()
            if existing:
                self.send_json(200, {"candle": row_to_candle_dto(existing)})
                return

            settings_row = conn.execute("SELECT * FROM candle_settings WHERE id = 1").fetchone()
            ritual_date = settings_row["next_ritual_date"] if settings_row else "每月固定點燭日"

            now = utc_now_iso()
            cursor = conn.execute(
                """
                INSERT INTO candle_orders (
                    user_id, transaction_id, product_id, plan_type, plan_title, price_display,
                    theme, custom_theme, wish_text, ritual_date, status, created_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?)
                """,
                (
                    user["id"],
                    tx_id,
                    product_id,
                    plan_type,
                    plan_title,
                    price_display,
                    theme,
                    custom_theme,
                    wish_text,
                    ritual_date,
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM candle_orders WHERE id = ?", (cursor.lastrowid,)).fetchone()
            self.send_json(201, {"candle": row_to_candle_dto(row)})

    def handle_admin_login(self) -> None:
        data = self.read_json_body(max_bytes=4096)
        if data is None:
            return
        pw = str(data.get("password", ""))
        if not hmac.compare_digest(pw, ADMIN_PASSWORD):
            self.send_json(401, {"error": "店主密碼不正確"})
            return
        token = secrets.token_urlsafe(32)
        with get_db() as conn:
            conn.execute(
                "INSERT INTO admin_sessions (token, created_at) VALUES (?, ?)",
                (token, utc_now_iso()),
            )
        self.send_json(200, {"adminToken": token})

    def save_uploaded_media(
        self,
        data: dict[str, Any],
        prefix: str,
        existing_audio: str | None,
        existing_photo: str | None,
    ) -> tuple[str | None, str | None] | None:
        audio_filename = existing_audio
        if data.get("removeAudio"):
            audio_filename = None
        elif data.get("audioBase64"):
            ext = str(data.get("audioExt", "m4a")).lower().lstrip(".")
            if ext not in VALID_AUDIO_EXTS:
                ext = "m4a"
            try:
                raw_audio = base64.b64decode(data["audioBase64"])
            except Exception:
                self.send_json(400, {"error": "語音資料解碼失敗"})
                return None
            audio_filename = f"{prefix}_audio_{secrets.token_hex(4)}.{ext}"
            with open(os.path.join(UPLOAD_AUDIO_DIR, audio_filename), "wb") as f:
                f.write(raw_audio)

        photo_filename = existing_photo
        if data.get("removePhoto"):
            photo_filename = None
        elif data.get("photoBase64"):
            ext = str(data.get("photoExt", "jpg")).lower().lstrip(".")
            if ext not in VALID_PHOTO_EXTS:
                ext = "jpg"
            try:
                raw_photo = base64.b64decode(data["photoBase64"])
            except Exception:
                self.send_json(400, {"error": "照片資料解碼失敗"})
                return None
            photo_filename = f"{prefix}_photo_{secrets.token_hex(4)}.{ext}"
            with open(os.path.join(UPLOAD_PHOTO_DIR, photo_filename), "wb") as f:
                f.write(raw_photo)

        return audio_filename, photo_filename

    def handle_admin_reply(self, consultation_id: int) -> None:
        data = self.read_json_body(max_bytes=25 * 1024 * 1024)
        if data is None:
            return

        with get_db() as conn:
            if not self.is_valid_admin(conn):
                self.send_json(401, {"error": "請先登入店主後台"})
                return

            existing = conn.execute("SELECT * FROM consultations WHERE id = ?", (consultation_id,)).fetchone()
            if not existing:
                self.send_json(404, {"error": "找不到該筆占卜訂單"})
                return

            drawn_cards = data.get("drawnCards", [])
            if not isinstance(drawn_cards, list):
                self.send_json(400, {"error": "抽牌格式不正確"})
                return
            sala_reply = str(data.get("salaReply", "")).strip()

            media = self.save_uploaded_media(
                data,
                f"order_{consultation_id}",
                existing["audio_filename"],
                existing["photo_filename"],
            )
            if media is None:
                return
            audio_filename, photo_filename = media

            if not sala_reply and not audio_filename:
                self.send_json(400, {"error": "請至少填寫文字解答或附上一段語音回覆"})
                return

            conn.execute(
                """
                UPDATE consultations
                SET drawn_cards_json = ?, sala_reply = ?, audio_filename = ?,
                    photo_filename = ?, status = 'answered', answered_at = ?
                WHERE id = ?
                """,
                (
                    json.dumps(drawn_cards, ensure_ascii=False),
                    sala_reply,
                    audio_filename,
                    photo_filename,
                    utc_now_iso(),
                    consultation_id,
                ),
            )
            updated = conn.execute(
                """
                SELECT c.*, u.username, u.name, u.birth_date, u.has_exact_birth_time,
                       u.birth_hour, u.birth_minute, u.birth_region
                FROM consultations c
                JOIN users u ON u.id = c.user_id
                WHERE c.id = ?
                """,
                (consultation_id,),
            ).fetchone()
            self.send_json(200, {"consultation": row_to_consultation_dto(updated, include_user=True)})

    def handle_admin_update_candle_settings(self) -> None:
        data = self.read_json_body(max_bytes=16384)
        if data is None:
            return
        with get_db() as conn:
            if not self.is_valid_admin(conn):
                self.send_json(401, {"error": "請先登入店主後台"})
                return

            next_date = str(data.get("nextRitualDate", "")).strip()
            title = str(data.get("ritualTitle", "")).strip()
            note = str(data.get("ritualNote", "")).strip()
            if not next_date or not title:
                self.send_json(400, {"error": "請填寫固定點燭日期與儀式名稱"})
                return

            conn.execute(
                """
                UPDATE candle_settings
                SET next_ritual_date = ?, ritual_title = ?, ritual_note = ?, updated_at = ?
                WHERE id = 1
                """,
                (next_date, title, note, utc_now_iso()),
            )
            row = conn.execute("SELECT * FROM candle_settings WHERE id = 1").fetchone()
            self.send_json(200, {"settings": row_to_candle_settings_dto(row)})

    def handle_admin_complete_candle(self, candle_id: int) -> None:
        data = self.read_json_body(max_bytes=25 * 1024 * 1024)
        if data is None:
            return

        with get_db() as conn:
            if not self.is_valid_admin(conn):
                self.send_json(401, {"error": "請先登入店主後台"})
                return

            existing = conn.execute("SELECT * FROM candle_orders WHERE id = ?", (candle_id,)).fetchone()
            if not existing:
                self.send_json(404, {"error": "找不到該筆點蠟燭訂單"})
                return

            sala_note = str(data.get("salaNote", "")).strip()
            media = self.save_uploaded_media(
                data,
                f"candle_{candle_id}",
                existing["audio_filename"],
                existing["photo_filename"],
            )
            if media is None:
                return
            audio_filename, photo_filename = media

            if not sala_note and not audio_filename and not photo_filename:
                self.send_json(400, {"error": "請至少附上實拍燭火照片、能量解讀文字或語音祝福"})
                return

            conn.execute(
                """
                UPDATE candle_orders
                SET sala_note = ?, audio_filename = ?, photo_filename = ?,
                    status = 'lit', completed_at = ?
                WHERE id = ?
                """,
                (sala_note, audio_filename, photo_filename, utc_now_iso(), candle_id),
            )
            updated = conn.execute(
                """
                SELECT c.*, u.username, u.name, u.birth_date, u.has_exact_birth_time,
                       u.birth_hour, u.birth_minute, u.birth_region
                FROM candle_orders c
                JOIN users u ON u.id = c.user_id
                WHERE c.id = ?
                """,
                (candle_id,),
            ).fetchone()
            self.send_json(200, {"candle": row_to_candle_dto(updated, include_user=True)})


def main() -> None:
    init_db()
    server = ThreadingHTTPServer((HOST, PORT), SalaAPIHandler)
    print(f"Sala Backend v3 running at http://{HOST}:{PORT} (Admin: http://127.0.0.1:{PORT}/admin)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down Sala Backend...")
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
