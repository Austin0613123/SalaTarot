#!/usr/bin/env python3
"""快速檢視已註冊到 Sala 後端資料庫的會員清單（不含密碼雜湊）"""

import os
import sqlite3

DB_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sala_users.db")

if not os.path.exists(DB_PATH):
    print("尚未建立資料庫，請先啟動 server.py 並完成一筆註冊。")
    raise SystemExit(0)

conn = sqlite3.connect(DB_PATH)
conn.row_factory = sqlite3.Row
rows = conn.execute(
    "SELECT id, username, name, birth_date, has_exact_birth_time, birth_hour, birth_minute, birth_region, created_at FROM users ORDER BY id DESC"
).fetchall()

if not rows:
    print("目前尚無註冊會員。")
else:
    print(f"共 {len(rows)} 位註冊會員：")
    for r in rows:
        time_str = f"{r['birth_hour']:02d}:{r['birth_minute']:02d}" if r["has_exact_birth_time"] else "未填"
        print(
            f"  #{r['id']} | 帳號: {r['username']} | 名字: {r['name']} | 生日: {r['birth_date']} ({time_str}) | 地區: {r['birth_region']} | 註冊時間: {r['created_at']}"
        )
