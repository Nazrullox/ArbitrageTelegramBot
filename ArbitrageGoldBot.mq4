//+------------------------------------------------------------------+
//|                   ArbitrageGoldBot.mq4                          |
//|   Simple MT4 EA: MA based entries + CSV logging                  |
//+------------------------------------------------------------------+
#property strict
extern double LotSize = 0.1;
extern int StopLoss = 300;
extern int TakeProfit = 600;
extern int MA_Period = 50;
extern string LogFile = "ProfitLog_MT4.csv";

int ticket = -1;
double last_ma = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int init()
  {
   last_ma = iMA(NULL, PERIOD_H1, MA_Period, 0, MODE_SMA, PRICE_CLOSE, 1);
   return(0);
  }
//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
int start()
  {
   double ma = iMA(NULL, PERIOD_H1, MA_Period, 0, MODE_SMA, PRICE_CLOSE, 0);
   double ask = MarketInfo(Symbol(), MODE_ASK);
   double bid = MarketInfo(Symbol(), MODE_BID);

   // new cross
   if(ticket < 0)
     {
      if(ask > ma && last_ma <= ma)
        {
         ticket = OrderSend(Symbol(), OP_BUY, LotSize, ask, 3, ask - StopLoss*Point, ask + TakeProfit*Point, "BuyGold", 0, 0, clrGreen);
         if(ticket>0) LogToCSV("BUY", 0.0);
        }
      else if(bid < ma && last_ma >= ma)
        {
         ticket = OrderSend(Symbol(), OP_SELL, LotSize, bid, 3, bid + StopLoss*Point, bid - TakeProfit*Point, "SellGold", 0, 0, clrRed);
         if(ticket>0) LogToCSV("SELL", 0.0);
        }
     }

   last_ma = ma;
   // check closed orders and log profit
   for(int i=OrdersHistoryTotal()-1;i>=0;i--)
     {
      if(OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
        {
         if(OrderSymbol()==Symbol())
           {
            double profit = OrderProfit();
            datetime t = OrderCloseTime();
            // write to file
            int fh = FileOpen(LogFile, FILE_CSV|FILE_WRITE|FILE_READ|FILE_ANSI|FILE_APPEND);
            if(fh!=INVALID_HANDLE)
              {
               FileWrite(fh, TimeToStr(t), Symbol(), DoubleToString(profit,2));
               FileClose(fh);
              }
           }
        }
     }

   return(0);
  }
//+------------------------------------------------------------------+
//| Simple CSV logger for MT4                                         |
//+------------------------------------------------------------------+
void LogToCSV(string side, double profit)
  {
   int fh = FileOpen(LogFile, FILE_CSV|FILE_READ|FILE_WRITE|FILE_ANSI|FILE_APPEND);
   if(fh!=INVALID_HANDLE)
     {
      FileWrite(fh, TimeToStr(TimeCurrent()), side, DoubleToString(profit,2));
      FileClose(fh);
     }
  }
//+------------------------------------------------------------------+
