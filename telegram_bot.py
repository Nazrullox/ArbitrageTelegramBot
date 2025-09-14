import os
import telebot
import csv
from datetime import datetime
from collections import defaultdict
import time

# Token va CHAT_ID ni environment variables orqali oling
TOKEN = os.getenv("TOKEN") or "8416834449:AAGNAh8eBOKfWEce8pnJMiVt-ch8Hi8yJVg"
CHAT_ID = os.getenv("CHAT_ID") or "6768212190"
CSV_FILE = 'ProfitLog.csv'

bot = telebot.TeleBot(TOKEN)

# 📊 Bugungi foyda hisoblash
def get_today_profit():
    total = 0
    today = datetime.now().strftime('%Y.%m.%d')
    try:
        with open(CSV_FILE, newline='') as f:
            reader = csv.reader(f)
            for row in reader:
                if today in row[0]:
                    total += float(row[2])
    except Exception as e:
        return f"⚠️ Fayl o‘qishda xatolik: {e}"
    return f"📊 Bugungi foyda: {round(total, 2)} USD"

# 📈 Statistik tahlil
def analyze_profit_by_day():
    daily_profit = defaultdict(float)
    hourly_profit = defaultdict(float)
    try:
        with open(CSV_FILE, newline='') as f:
            reader = csv.reader(f)
            for row in reader:
                dt = datetime.strptime(row[0], "%Y.%m.%d %H:%M")
                profit = float(row[2])
                daily_profit[dt.strftime("%A")] += profit
                hourly_profit[dt.hour] += profit

        if not daily_profit or not hourly_profit:
            return "Statistika uchun yetarli ma’lumot yo‘q."

        best_day = max(daily_profit, key=daily_profit.get)
        best_hour = max(hourly_profit, key=hourly_profit.get)

        return (f"📈 Statistik xulosa:\n"
                f"Eng foydali kun: {best_day} ({daily_profit[best_day]:.2f} USD)\n"
                f"Eng foydali soat: {best_hour}:00 ({hourly_profit[best_hour]:.2f} USD)")
    except Exception as e:
        return f"⚠️ Statistikani o‘qishda xatolik: {e}"

# === Telegram komandalar ===
@bot.message_handler(commands=['profit'])
def send_profit(message):
    if str(message.chat.id) == CHAT_ID:
        bot.send_message(message.chat.id, get_today_profit())

@bot.message_handler(commands=['stats'])
def send_stats(message):
    if str(message.chat.id) == CHAT_ID:
        bot.send_message(message.chat.id, analyze_profit_by_day())

# === Barqaror polling ===
if __name__ == '__main__':
    while True:
        try:
            print('🤖 Bot ishga tushdi...')
            bot.polling(non_stop=True, timeout=60, long_polling_timeout=60)
        except Exception as e:
            print(f'⚠️ Xatolik: {e}. 5 soniyadan so‘ng qayta uriniladi...')
            time.sleep(5)
