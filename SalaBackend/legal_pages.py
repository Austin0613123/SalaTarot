"""
Sala App Store 合規公開頁面（隱私權政策、使用條款、技術支援）
由 SalaBackend 直接託管於 /privacy、/terms、/support
"""

from __future__ import annotations

import html as html_lib


def _wrap_page(title: str, subtitle: str, body_html: str) -> str:
    safe_title = html_lib.escape(title)
    safe_subtitle = html_lib.escape(subtitle)
    return f"""<!DOCTYPE html>
<html lang="zh-Hant">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>{safe_title} · Sala</title>
  <style>
    :root {{
      --bg: #FAF6F0;
      --card: #FFFFFF;
      --ink: #2C221E;
      --muted: #6F615A;
      --accent: #A5734E;
      --border: #EAE0D5;
    }}
    * {{ box-sizing: border-box; }}
    body {{
      margin: 0;
      padding: 32px 16px 64px;
      background: var(--bg);
      color: var(--ink);
      font-family: -apple-system, BlinkMacSystemFont, "PingFang TC", "Noto Sans TC", "Helvetica Neue", sans-serif;
      line-height: 1.75;
    }}
    .wrap {{
      max-width: 720px;
      margin: 0 auto;
      background: var(--card);
      border: 1px solid var(--border);
      border-radius: 20px;
      padding: 32px 26px;
      box-shadow: 0 8px 30px rgba(44, 34, 30, 0.05);
    }}
    .brand {{
      font-size: 13px;
      letter-spacing: 0.14em;
      text-transform: uppercase;
      color: var(--accent);
      font-weight: 600;
      margin-bottom: 6px;
    }}
    h1 {{
      margin: 0 0 8px;
      font-size: 26px;
      line-height: 1.3;
    }}
    .subtitle {{
      color: var(--muted);
      font-size: 14px;
      margin: 0 0 24px;
      padding-bottom: 18px;
      border-bottom: 1px solid var(--border);
    }}
    h2 {{
      font-size: 17px;
      margin: 26px 0 8px;
      color: var(--ink);
    }}
    p, li {{
      font-size: 15px;
      color: #3D312C;
    }}
    ul {{
      padding-left: 20px;
      margin: 8px 0 14px;
    }}
    a {{
      color: var(--accent);
      text-decoration: none;
    }}
    a:hover {{ text-decoration: underline; }}
    .nav {{
      margin-top: 32px;
      padding-top: 18px;
      border-top: 1px solid var(--border);
      display: flex;
      flex-wrap: wrap;
      gap: 16px;
      font-size: 14px;
    }}
    .card-box {{
      background: #FBF8F4;
      border: 1px solid var(--border);
      border-radius: 12px;
      padding: 16px 18px;
      margin: 14px 0;
    }}
  </style>
</head>
<body>
  <main class="wrap">
    <div class="brand">SALA · TAROT &amp; ASTROLOGY</div>
    <h1>{safe_title}</h1>
    <p class="subtitle">{safe_subtitle}</p>
    {body_html}
    <nav class="nav">
      <a href="/privacy">隱私權政策</a>
      <a href="/terms">使用條款</a>
      <a href="/support">技術支援</a>
    </nav>
  </main>
</body>
</html>
"""


def render_privacy_html(support_email: str) -> str:
    safe_email = html_lib.escape(support_email)
    body = f"""
    <p>歡迎使用 <strong>Sala</strong>（以下簡稱「本 App」）。我們重視您的個人隱私，並致力於保護您在使用本服務時所提供的資料。本隱私權政策說明我們收集哪些資料、如何使用這些資料，以及您擁有的權利。</p>

    <h2>一、我們收集的資料</h2>
    <ul>
      <li><strong>帳號與基本資料</strong>：當您註冊帳號時，我們會收集您自訂的帳號名稱、暱稱，以及經加密雜湊處理的密碼（我們無法還原您的原始密碼）。</li>
      <li><strong>星盤與個人化資料</strong>：您主動填寫的出生日期、出生時間（選填）與出生所在地區，用於計算太陽、月亮、上升星座與每日運勢。</li>
      <li><strong>諮詢與祈願內容</strong>：當您購買「塔羅親算」或預約「每月許願點蠟燭儀式」時，我們會保存您輸入的問題、背景說明、許願主題與願望內容，以便店主 Sala 為您完成專屬解讀與儀式，並於 App 內回覆實拍照、文字或語音。</li>
      <li><strong>購買交易識別碼</strong>：所有付費均透過 Apple App Store 內購（In-App Purchase）完成。我們僅保存 Apple 回傳的交易識別碼、商品類型與顯示價格作為訂單核對之用，<strong>不會</strong>接觸或儲存您的信用卡或付款帳戶資訊。</li>
    </ul>

    <h2>二、資料使用方式</h2>
    <ul>
      <li>提供並維持會員登入、星盤計算、每日指引與個人抽牌紀錄功能。</li>
      <li>交付您購買的塔羅親算回覆與點蠟燭儀式實拍及解讀。</li>
      <li>處理客服聯繫、問題排解與服務品質維護。</li>
      <li>我們<strong>不會</strong>將您的個人資料出售、出租或用於跨 App 廣告追蹤。</li>
    </ul>

    <h2>三、資料保存與刪除帳號</h2>
    <p>我們僅於您使用本服務期間保存您的資料。您隨時可以在 App 內進入<strong>「個人檔案 → 刪除帳號」</strong>，一鍵永久刪除您的帳號、登入工作階段、所有塔羅親算紀錄、點蠟燭預約紀錄以及相關附件檔案。刪除動作無法復原。</p>

    <h2>四、資料安全</h2>
    <p>我們使用 HTTPS 加密傳輸與加鹽雜湊演算法（scrypt）保護您的帳號密碼與通訊內容，並限制僅授權管理員為履行服務所需存取相關訂單資料。</p>

    <h2>五、兒童隱私</h2>
    <p>本 App 並非專為 13 歲以下兒童設計，亦不會刻意收集未滿 13 歲兒童之個人資料。</p>

    <h2>六、聯絡我們</h2>
    <p>若您對本隱私權政策或個人資料有任何疑問，請來信至：<a href="mailto:{safe_email}">{safe_email}</a>。</p>
    """
    return _wrap_page("隱私權政策", "最後更新日期：2026 年 12 月", body)


def render_terms_html(support_email: str) -> str:
    safe_email = html_lib.escape(support_email)
    body = f"""
    <p>感謝您使用 <strong>Sala</strong>（以下簡稱「本 App」）。當您下載、註冊或使用本 App，即表示您同意遵守以下使用條款。</p>

    <h2>一、服務內容與性質聲明</h2>
    <p>本 App 提供塔羅牌抽牌指引、星座星盤解析、天使訊息、由店主 Sala 親自回覆的塔羅深度親算，以及每月許願點蠟燭儀式預約等心靈療癒與生活參考服務。</p>
    <div class="card-box">
      <strong>免責聲明：</strong>所有占卜解讀、運勢分析與祈願儀式皆屬於心靈探索、娛樂與生活靈感參考，不構成任何醫療、心理治療、法律、財務或投資建議。重要人生決定請務必諮詢相關領域專業人士。
    </div>

    <h2>二、App 內購買項目與自動續訂條款</h2>
    <ul>
      <li><strong>單次消耗型服務</strong>：包含「單牌深度占卜」、「三張牌陣深度占卜」與「本月許願點蠟燭（單月預約）」，購買確認後將直接向您的 Apple ID 帳戶扣款。</li>
      <li><strong>每月自動續訂服務（「每月點蠟燭守護訂閱」）</strong>：
        <ul>
          <li>訂閱週期：每月自動續訂（1 個月）。</li>
          <li>價格：以購買時 App Store 顯示之當地貨幣金額為準。</li>
          <li>扣款與續訂：確認購買後費用將由您的 Apple ID 帳戶收取。除非您在目前訂閱週期結束前至少 24 小時關閉自動續訂，否則訂閱將自動續期並於到期前 24 小時內向帳戶扣款。</li>
          <li>管理與取消：您可隨時前往 iPhone 的<strong>「設定 → Apple 帳號 → 訂閱項目」</strong>管理或取消訂閱。</li>
          <li>恢復購買：若更換裝置或重新安裝 App，可於點蠟燭頁面點擊「恢復購買」同步您的有效訂閱狀態。</li>
        </ul>
      </li>
      <li>退款事宜統一依 Apple App Store 官方退款政策辦理。</li>
    </ul>

    <h2>三、使用者行為規範</h2>
    <p>您同意妥善保管自己的帳號與密碼，並於提交親算問題或許願內容時，不散布違法、騷擾、侵權或不當內容。我們保留對違反規範之帳號暫停或終止服務的權利。</p>

    <h2>四、智慧財產權</h2>
    <p>本 App 內之介面設計、文字解讀、音效與相關內容均受著作權保護，未經授權不得作為商業重製或散布。</p>

    <h2>五、條款修訂與聯絡方式</h2>
    <p>我們可能因應服務調整更新本條款，並於本頁面公布最新版本。如有任何疑問，請聯絡：<a href="mailto:{safe_email}">{safe_email}</a>。</p>
    """
    return _wrap_page("使用條款與訂閱服務條款", "最後更新日期：2026 年 12 月", body)


def render_support_html(support_email: str) -> str:
    safe_email = html_lib.escape(support_email)
    body = f"""
    <p>如果您在使用 <strong>Sala</strong> 時遇到任何問題、訂單疑問或建議，歡迎隨時與我們聯繫。</p>

    <div class="card-box">
      <p style="margin:0 0 6px;"><strong>客服信箱：</strong><a href="mailto:{safe_email}">{safe_email}</a></p>
      <p style="margin:0;color:#6F615A;font-size:14px;">我們通常會於 1–2 個工作天內回覆您的來信。來信時若涉及訂單問題，請一併提供您的 Sala 帳號名稱以加快處理。</p>
    </div>

    <h2>常見問題</h2>
    <ul>
      <li><strong>忘記或需要取消每月點蠟燭訂閱？</strong><br />請前往 iPhone「設定 → Apple 帳號 → 訂閱項目 → Sala」即可隨時管理或取消自動續訂。</li>
      <li><strong>換新手機後如何恢復訂閱？</strong><br />登入同一個 Apple ID 與 Sala 帳號，並在「點蠟燭儀式」頁面點擊「恢復購買」。</li>
      <li><strong>如何永久刪除我的帳號與資料？</strong><br />登入 App 後，點擊首頁右上角個人檔案，滑動至底部選擇「刪除帳號」並確認，即可立即永久刪除所有資料。</li>
      <li><strong>親算與點蠟燭何時會收到回覆？</strong><br />塔羅親算將於下單後依序由店主 Sala 親自抽牌並於 App 內回覆；點蠟燭儀式會於每月公告的固定點燭日完成後送上實拍照與解讀。</li>
    </ul>
    """
    return _wrap_page("技術支援與聯絡我們", "Sala App 官方支援中心", body)
