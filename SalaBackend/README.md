# Sala Backend API (`@sala_tarot`)

專為 **Sala** iPhone App 打造的輕量會員註冊／登入後端服務（純 Python 3 標準函式庫 + SQLite，零外部套件依賴）。

## 核心功能
- **帳號唯一性保證**：SQLite `username_lower UNIQUE` 約束（不分大小寫，重複註冊回傳 `409 Conflict`）。
- **密碼安全加密**：`scrypt` + 16-byte 隨機鹽值加密，資料庫不存明碼。
- **資料回傳與同步**：儲存與更新會員的帳號、名字、出生日期、可選具體出生時間與地區；每日抽牌與占卜紀錄維持在手機本機端保存。

## 本機啟動方式
```bash
cd /Users/austin/Desktop/塔羅牌/SalaBackend
python3 server.py
```
預設監聽 `http://127.0.0.1:8787`（模擬器可直接連線）。

## 查看已註冊會員資料
```bash
python3 /Users/austin/Desktop/塔羅牌/SalaBackend/list_users.py
```

## API 端點
- `GET /health`：健康檢查
- `GET /api/auth/check-username?username=xxx`：即時檢查帳號是否可用
- `POST /api/auth/register`：註冊新帳號並回傳 `{ token, user }`
- `POST /api/auth/login`：帳號密碼登入並回傳 `{ token, user }`
- `GET /api/profile`：取得目前登入者資料（需 `Authorization: Bearer <token>`）
- `PUT /api/profile`：更新名字／生日／出生時間／地區（需 `Authorization: Bearer <token>`）
- `POST /api/auth/logout`：登出並移除 Session Token

## 部署至雲端
可直接部署至 Render、Railway、Fly.io 或自架主機（支援 `PORT` 與 `DB_PATH` 環境變數），部署完成後只要修改 App 內 `SalaAuthAPI.swift` 的 `baseURL` 即可正式上線。
