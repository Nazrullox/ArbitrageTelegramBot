# Arbitrage Telegram Bot (MT4 + MT5 + Python bot)

Ushbu paket: 
- `ArbitrageGoldBot.mq5` — MetaTrader 5 uchun Expert Advisor (MA asosida savdo, Telegram va CSV log).
- `ArbitrageGoldBot.mq4` — MetaTrader 4 uchun soddalashtirilgan EA.
- `telegram_bot.py` — Telegram bot Python kodi (ProfitLog.csv faylidan ma'lumot o'qiydi).
- `ProfitLog.csv` — namunaviy log fayl (sample).
- `requirements.txt` — Python kutubxonalari.
- `README.md` — qisqacha yo'riqnoma.

## Qanday ishlatish
1. MT5 uchun `.mq5` faylni `MQL5/Experts/` papkaga qo'ying va MetaTrader 5 terminalda compile qiling. `Tools->Options->Expert Advisors` da `Allow WebRequest for listed URL` ga `https://api.telegram.org` ni qo'shing.
2. MT4 uchun `.mq4` faylni `MQL4/Experts/` papkaga qo'ying va MetaTrader 4 terminalda compile qiling.
3. Python botni server yoki lokal mashinada ishga tushiring:
   - `pip install -r requirements.txt`
   - `export TOKEN=your_bot_token` va `export CHAT_ID=your_chat_id` (Windows: `set`).
   - `python3 telegram_bot.py`
4. Railway yoki boshqa hostga joylash uchun GitHub repository yarating va fayllarni yuklang (README ni qarang).

## Eslatmalar
- `Telegram` token va `CHAT_ID` ni o'zingizni qiymat bilan almashtiring yoki environment variables orqali belgilang.
- MT5 uchun Telegramga WebRequest yuborish uchun `https://api.telegram.org` ni ruxsat etishni unutmang.
