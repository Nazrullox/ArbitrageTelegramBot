//+------------------------------------------------------------------+
//|                   ArbitrageGoldBot.mq5                          |
//|   EA: Savdo + Telegram + Log + Risk Monitoring                   |
//+------------------------------------------------------------------+
#include <Trade\Trade.mqh>
CTrade trade;

//=== INPUT SETTINGS ===//
input double LotSize = 0.1;
input int StopLoss = 300;
input int TakeProfit = 600;
input int MA_Period = 50;
input string TelegramToken = "YOUR_BOT_TOKEN";
input string TelegramChatID = "YOUR_CHAT_ID";
input string LogFile = "ProfitLog.csv";
input double MaxLossThreshold = -100.0;

//=== GLOBALS ===//
int ma_handle;
datetime last_report = 0;
datetime last_week_report = 0;

//+------------------------------------------------------------------+
//| Initialization                                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   ma_handle = iMA(_Symbol, PERIOD_H1, MA_Period, 0, MODE_SMA, PRICE_CLOSE);
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Main Tick                                                        |
//+------------------------------------------------------------------+
void OnTick()
{
   double ma_value[];
   if(CopyBuffer(ma_handle, 0, 0, 1, ma_value) < 0) return;

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   // Savdo ochilmagan bo‘lsa, shartni tekshirish
   if(!PositionSelect(_Symbol))
   {
      if(ask > ma_value[0])
         trade.Buy(LotSize, _Symbol, ask, ask - StopLoss * _Point, ask + TakeProfit * _Point, "Buy Gold");
      else if(bid < ma_value[0])
         trade.Sell(LotSize, _Symbol, bid, bid + StopLoss * _Point, bid - TakeProfit * _Point, "Sell Gold");
   }

   // Hisobot va buyruqlarni tekshirish
   CheckDailyReport();
   CheckWeeklyReport();
   CheckTelegramCommand();
}

//+------------------------------------------------------------------+
//| Trade Transaction Handler                                        |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans, const MqlTradeRequest &request, const MqlTradeResult &result)
{
   if(trans.type == TRADE_TRANSACTION_DEAL_ADD)
   {
      double profit = trans.profit;
      string symbol = trans.symbol;
      string msg = "📈 Savdo yakuni:\nSymbol: " + symbol + "\nProfit: " + DoubleToString(profit, 2) + " USD";
      SendTelegram(msg);
      LogToCSV(symbol, profit);

      if(profit < 0)
      {
         string alert = "⚠️ Zararli savdo!\nSymbol: " + symbol + "\nZarar: " + DoubleToString(profit, 2) + " USD";
         SendTelegram(alert);

         if(profit < MaxLossThreshold)
         {
            SendTelegram("❌ Limitdan katta zarar! Pozitsiya yopildi.");
            // Try to close positions for the symbol
            for(int i=PositionsTotal()-1;i>=0;i--)
            {
               if(PositionGetSymbol(i)==symbol) trade.PositionClose(symbol);
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Telegram Message Sender                                          |
//+------------------------------------------------------------------+
void SendTelegram(string msg)
{
   char post[];
   string url = "https://api.telegram.org/bot" + TelegramToken +
                "/sendMessage?chat_id=" + TelegramChatID +
                "&text=" + msg;
   ResetLastError();
   int res = WebRequest("GET", url, "", NULL, 5000, post, NULL);
   if(res == -1)
      Print("❌ Telegram so‘rovida xatolik: ", GetLastError());
}

//+------------------------------------------------------------------+
//| CSV Logger                                                       |
//+------------------------------------------------------------------+
void LogToCSV(string symbol, double profit)
{
   int file_handle = FileOpen(LogFile, FILE_CSV | FILE_READ | FILE_WRITE | FILE_ANSI | FILE_APPEND);
   if(file_handle != INVALID_HANDLE)
   {
      FileWrite(file_handle, TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES), symbol, DoubleToString(profit, 2));
      FileClose(file_handle);
   }
   else
   {
      Print("❌ Fayl ochilmadi: ", GetLastError());
   }
}

//+------------------------------------------------------------------+
//| Daily Report                                                     |
//+------------------------------------------------------------------+
void CheckDailyReport()
{
   datetime now = TimeCurrent();
   if(TimeHour(now) == 23 && TimeMinute(now) >= 58 && TimeMinute(now) <= 59 &&
      TimeDay(now) != TimeDay(last_report))
   {
      last_report = now;
      double total = GetDailyProfit();
      string msg = "📊 Kunlik foyda: " + DoubleToString(total, 2) + " USD";
      SendTelegram(msg);
   }
}

//+------------------------------------------------------------------+
//| Weekly Report                                                    |
//+------------------------------------------------------------------+
void CheckWeeklyReport()
{
   datetime now = TimeCurrent();
   if(TimeDayOfWeek(now) == 0 && TimeHour(now) == 23 && TimeMinute(now) >= 58 &&
      TimeMinute(now) <= 59 && TimeDay(now) != TimeDay(last_week_report))
   {
      last_week_report = now;
      double weekly_profit = GetWeeklyProfit();
      string msg = "📊 Haftalik foyda: " + DoubleToString(weekly_profit, 2) + " USD";
      SendTelegram(msg);
   }
}

double GetWeeklyProfit()
{
   double total = 0;
   int file_handle = FileOpen(LogFile, FILE_CSV | FILE_READ | FILE_ANSI);
   if(file_handle != INVALID_HANDLE)
   {
      datetime now = TimeCurrent();
      datetime week_start = now - 7 * 86400;
      while(!FileIsEnding(file_handle))
      {
         string date = FileReadString(file_handle);
         string symbol = FileReadString(file_handle);
         double profit = FileReadNumber(file_handle);
         datetime entry_time = StringToTime(date);
         if(entry_time >= week_start && entry_time <= now)
            total += profit;
      }
      FileClose(file_handle);
   }
   return total;
}

//+------------------------------------------------------------------+
//| Daily Profit Calculator                                          |
//+------------------------------------------------------------------+
double GetDailyProfit()
{
   double total_profit = 0;
   int file_handle = FileOpen(LogFile, FILE_CSV | FILE_READ | FILE_ANSI);
   if(file_handle != INVALID_HANDLE)
   {
      while(!FileIsEnding(file_handle))
      {
         string date = FileReadString(file_handle);
         string symbol = FileReadString(file_handle);
         double profit = FileReadNumber(file_handle);
         if(StringFind(date, TimeToString(TimeCurrent(), TIME_DATE)) >= 0)
            total_profit += profit;
      }
      FileClose(file_handle);
   }
   return total_profit;
}

//+------------------------------------------------------------------+
//| Report Best Day                                                  |
//+------------------------------------------------------------------+
void ReportBestDay()
{
   double daily_profit[7];
   ArrayInitialize(daily_profit,0);
   string day_names[7] = {"Yakshanba","Dushanba","Seshanba","Chorshanba","Payshanba","Juma","Shanba"};

   int file_handle = FileOpen(LogFile, FILE_CSV | FILE_READ | FILE_ANSI);
   if(file_handle != INVALID_HANDLE)
   {
      while(!FileIsEnding(file_handle))
      {
         string date = FileReadString(file_handle);
         string symbol = FileReadString(file_handle);
         double profit = FileReadNumber(file_handle);
         datetime entry_time = StringToTime(date);
         int day_index = TimeDayOfWeek(entry_time);
         daily_profit[day_index] += profit;
      }
      FileClose(file_handle);
   }
   int best_index = ArrayMaximum(daily_profit);
   string msg = "🏆 Eng foydali kun: " + day_names[best_index] +
                " — " + DoubleToString(daily_profit[best_index], 2) + " USD";
   SendTelegram(msg);
}

//+------------------------------------------------------------------+
//| Telegram Command Handler                                         |
//+------------------------------------------------------------------+
void CheckTelegramCommand()
{
   char result[];
   string url = "https://api.telegram.org/bot" + TelegramToken + "/getUpdates";
   ResetLastError();
   int res = WebRequest("GET", url, "", NULL, 5000, result, NULL);
   if(res != -1)
   {
      string response = CharArrayToString(result);
      if(StringFind(response, "/report") >= 0)
      {
         double total = GetDailyProfit();
         string msg = "📈 Bugungi foyda: " + DoubleToString(total, 2) + " USD";
         SendTelegram(msg);
      }
      else if(StringFind(response, "/bestday") >= 0)
      {
         ReportBestDay();
      }
   }
}
