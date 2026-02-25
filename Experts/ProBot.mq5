//+------------------------------------------------------------------+
//|                                                       ProBot.mq5 |
//|                                                          ProBot  |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "ProBot"
#property link      "https://www.mql5.com"
#property version   "1.00"

#include <Trade\Trade.mqh>
#include "..\Include\ProBot\Indicators.mqh"
#include "..\Include\ProBot\RiskManager.mqh"
#include "..\Include\ProBot\Telegram.mqh"
#include "..\Include\ProBot\TradeManager.mqh"
#include "..\Include\ProBot\MLModule.mqh"

//+------------------------------------------------------------------+
//| Inputs                                                           |
//+------------------------------------------------------------------+
input group "=== General settings ===";
input bool     InpDemoMode          = true;        // Demo Mode (True/False)
input ulong    InpMagicNumber       = 123456;      // Magic Number
input string   InpSymbols           = "US100,US500,XAUUSD,XAGUSD,EURUSD,AUDUSD"; // Multi-Symbol List

input group "=== Risk Management ===";
input bool     InpUseFiatRisk       = false;       // Use Fiat amount instead of %
input double   InpFiatRiskAmount    = 50.0;        // Fiat Amount Risk (if true)
input double   InpRiskPercent       = 1.0;         // Risk per trade (%)
input double   InpStopLossPoints    = 500;         // Standard StopLoss (points)
input double   InpTakeProfitPoints  = 1000;        // Standard TakeProfit (points)

input group "=== Trade Management ===";
input int      InpMaxPositions      = 5;           // Max open positions per symbol
input bool     InpPyramiding        = true;        // Pyramiding (Add to winning positions)
input double   InpTrailingStart     = 300;         // Trailing Stop Start (points)
input double   InpTrailingStep      = 50;          // Trailing Stop Step (points)
input double   InpBEActivation      = 200;         // BreakEven Activation (points)
input double   InpBELock            = 20;          // BreakEven Lock (points)

input group "=== Indicators (MACD & BB) ===";
input int      InpMacdFast          = 85;          // MACD Fast EMA
input int      InpMacdSlow          = 26;          // MACD Slow EMA
input int      InpMacdSignal        = 9;           // MACD Signal SMA
input int      InpBbLength          = 134;         // Bollinger Bands Length
input double   InpBbDev             = 2.0;         // Bollinger Bands Deviation

input group "=== Machine Learning ===";
input bool     InpMLEnabled         = false;       // Enable Python ML Forecasting
input string   InpMLDataPath        = "ProBot_Data\\"; // CSV Data Path
input double   InpMLProbThreshold   = 0.60;        // Minimum probability to enter trade

input group "=== Telegram Notifications ===";
input bool     InpTelegramEnabled   = false;       // Enable Telegram Notifications
// Tokens are hardcoded below for convenience
const string   TELEGRAM_BOT_TOKEN   = "8575836113:AAFa8bi7Mjla9L9Faqk4e9wEzww9-l_AWuA";
const string   TELEGRAM_CHAT_ID     = "1385914494";

//+------------------------------------------------------------------+
//| Global Variables                                                 |
//+------------------------------------------------------------------+
CIndicators    g_indicators[];
CRiskManager   g_risk;
CTelegram      g_telegram;
CTradeManager  g_tradeManager;
CMLModule      g_ml;

string         g_symbols_arr[];
int            g_symbols_count = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   Print("Initializing ProBot...");
   
   // Parse symbols
   g_symbols_count = StringSplit(InpSymbols, ',', g_symbols_arr);
   if(g_symbols_count == 0)
   {
      Print("Error: No symbols provided.");
      return INIT_PARAMETERS_INCORRECT;
   }
   
   ArrayResize(g_indicators, g_symbols_count);
   
   // Initialize Modules
   g_risk.Init(InpRiskPercent, InpFiatRiskAmount, InpUseFiatRisk, InpStopLossPoints, InpTakeProfitPoints);
   g_telegram.Init(TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID, InpTelegramEnabled);
   g_tradeManager.Init(InpMagicNumber, InpMaxPositions, InpPyramiding, 
                       InpTrailingStart, InpTrailingStep, 
                       InpBEActivation, InpBELock);
   g_ml.Init(InpMLEnabled, InpMLEnabled, InpMLDataPath);
   
   for(int i = 0; i < g_symbols_count; i++)
   {
      string sym = g_symbols_arr[i];
      StringTrimLeft(sym);
      StringTrimRight(sym);
      g_symbols_arr[i] = sym;
      
      SymbolSelect(sym, true);
      
      if(!g_indicators[i].Init(sym, InpMacdFast, InpMacdSlow, InpMacdSignal, InpBbLength, InpBbDev))
      {
         Print("Failed to initialize indicators for: ", sym);
      }
   }
   
   g_telegram.SendMessage("\xF0\x9F\x9A\x80 <b>ProBot Started!</b> \nMode: " + (InpDemoMode ? "DEMO" : "LIVE"));
   
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   for(int i = 0; i < g_symbols_count; i++)
   {
      g_indicators[i].Deinit();
   }
   
   g_telegram.SendMessage("\xE2\x9D\x8C <b>ProBot Stopped!</b> \nReason: " + IntegerToString(reason));
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // Basic logic: We process each symbol.
   // Note: In MT5, OnTick() fires for the chart symbol.
   // For a true multi-currency EA, you'd trigger processing on timers or subscribe to OnBookEvent
   // Here we iterate all requested symbols on every tick of the main chart.
   
   for(int i = 0; i < g_symbols_count; i++)
   {
      string sym = g_symbols_arr[i];
      
      // Manage open trades
      g_tradeManager.ManageTrailingStop(sym);
      g_tradeManager.ManageBreakEven(sym);
      
      // We only evaluate new entries on a new bar of M1 (Scalping Entry)
      static datetime last_time[];
      if(ArraySize(last_time) != g_symbols_count) ArrayResize(last_time, g_symbols_count);
      
      datetime curr_time = iTime(sym, PERIOD_M1, 0);
      if(curr_time != last_time[i])
      {
         last_time[i] = curr_time;
         EvaluateEntry(i, sym);
      }
   }
}

//+------------------------------------------------------------------+
//| EvaluateEntry                                                    |
//+------------------------------------------------------------------+
void EvaluateEntry(int index, string symbol)
{
   // Trend: M15 MACD
   double macd_main_m15 = g_indicators[index].GetMACDMain(PERIOD_M15, 1);
   double macd_sig_m15  = g_indicators[index].GetMACDSignal(PERIOD_M15, 1);
   bool trend_up   = macd_main_m15 > macd_sig_m15 && macd_main_m15 > 0;
   bool trend_down = macd_main_m15 < macd_sig_m15 && macd_main_m15 < 0;
   
   // Setup: M5 Bollinger Bands
   double bb_upper_m5 = g_indicators[index].GetBBUpper(PERIOD_M5, 1);
   double bb_lower_m5 = g_indicators[index].GetBBLower(PERIOD_M5, 1);
   double close_m5    = iClose(symbol, PERIOD_M5, 1);
   
   bool setup_buy  = close_m5 < bb_lower_m5; // Price bounced of lower band or went through it
   bool setup_sell = close_m5 > bb_upper_m5; // Price bounced of upper band or went through it
   
   // Entry: M1 MACD Cross
   double macd_main_m1_0 = g_indicators[index].GetMACDMain(PERIOD_M1, 0);
   double macd_sig_m1_0  = g_indicators[index].GetMACDSignal(PERIOD_M1, 0);
   double macd_main_m1_1 = g_indicators[index].GetMACDMain(PERIOD_M1, 1);
   double macd_sig_m1_1  = g_indicators[index].GetMACDSignal(PERIOD_M1, 1);
   
   bool entry_buy  = (macd_main_m1_1 <= macd_sig_m1_1) && (macd_main_m1_0 > macd_sig_m1_0); // Bullish Cross
   bool entry_sell = (macd_main_m1_1 >= macd_sig_m1_1) && (macd_main_m1_0 < macd_sig_m1_0); // Bearish Cross
   
   // Pyramiding Entry Relaxations (add to winning positions even if not a fresh crossover or BB touch)
   if(InpPyramiding && g_tradeManager.PositionsCount(symbol) > 0)
   {
      if(g_tradeManager.CanOpenNewPosition(symbol, POSITION_TYPE_BUY))
      {
         setup_buy = true; // Ignore M5 BB for add-ons
         if(macd_main_m1_0 > macd_sig_m1_0) entry_buy = true; // Just need M1 MACD to be bullish
      }
      if(g_tradeManager.CanOpenNewPosition(symbol, POSITION_TYPE_SELL))
      {
         setup_sell = true; // Ignore M5 BB for add-ons
         if(macd_main_m1_0 < macd_sig_m1_0) entry_sell = true; // Just need M1 MACD to be bearish
      }
   }
   
   // Machine Learning (Optional Filtering)
   int ml_signal = 0; // 0 = Neutral, 1 = Buy, -1 = Sell
   if(InpMLEnabled)
   {
      double atr = iATR(symbol, PERIOD_M15, 14, 1); // Mock ATR
      double rsi = iRSI(symbol, PERIOD_M15, 14, PRICE_CLOSE, 1); // Mock RSI
      g_ml.ExportFeaturesCSV(symbol, macd_main_m15, rsi, atr, (bb_upper_m5 - bb_lower_m5));
      ml_signal = g_ml.ReadForecastingSignal(symbol, InpMLProbThreshold);
      
      // If ML is enabled but neutral/opposite, cancel signals
      if(ml_signal != 1) entry_buy = false;
      if(ml_signal != -1) entry_sell = false;
   }
   
   bool executed = false;
   
   // Execute Buy
   if(trend_up && setup_buy && entry_buy)
   {
      if(!g_tradeManager.CanOpenNewPosition(symbol, POSITION_TYPE_BUY))
      {
         Print("[", symbol, "] Buy signal ignored: Max positions reached.");
      }
      else
      {
         double lot = g_risk.CalculateLotSize(symbol);
         double sl = g_risk.CalculateSLPrice(symbol, SymbolInfoDouble(symbol, SYMBOL_ASK), ORDER_TYPE_BUY);
         double tp = g_risk.CalculateTPPrice(symbol, SymbolInfoDouble(symbol, SYMBOL_ASK), ORDER_TYPE_BUY);
         
         if(g_tradeManager.OpenBuy(symbol, lot, sl, tp, "ProBot Scalping Buy"))
         {
            executed = true;
            if(InpTelegramEnabled)
               g_telegram.SendMessage("\xF0\x9F\x9F\xA2 <b>BUY Executed</b>\nSymbol: " + symbol + "\nLot: " + DoubleToString(lot, 2));
         }
      }
   }
   
   // Execute Sell
   if(trend_down && setup_sell && entry_sell && !executed)
   {
      if(!g_tradeManager.CanOpenNewPosition(symbol, POSITION_TYPE_SELL))
      {
         Print("[", symbol, "] Sell signal ignored: Max positions reached.");
      }
      else
      {
         double lot = g_risk.CalculateLotSize(symbol);
         double sl = g_risk.CalculateSLPrice(symbol, SymbolInfoDouble(symbol, SYMBOL_BID), ORDER_TYPE_SELL);
         double tp = g_risk.CalculateTPPrice(symbol, SymbolInfoDouble(symbol, SYMBOL_BID), ORDER_TYPE_SELL);
         
         if(g_tradeManager.OpenSell(symbol, lot, sl, tp, "ProBot Scalping Sell"))
         {
            executed = true;
            if(InpTelegramEnabled)
               g_telegram.SendMessage("\xF0\x9F\x94\xB4 <b>SELL Executed</b>\nSymbol: " + symbol + "\nLot: " + DoubleToString(lot, 2));
         }
      }
   }
   
   // Print a single concise status log per minute if no entry was executed
   if(!executed)
   {
      string log = StringFormat("[%s] Status -> M15:%s | M5:%s | M1:%s", 
         symbol, 
         (trend_up ? "UP" : (trend_down ? "DOWN" : "FLAT")),
         (setup_buy ? "BuySetup" : (setup_sell ? "SellSetup" : "Wait")),
         (entry_buy ? "BullCross" : (entry_sell ? "BearCross" : "Wait"))
      );
      Print(log);
   }
}

//+------------------------------------------------------------------+
//| Mock Standard iATR / iRSI wrappers (For ML Features)             |
//+------------------------------------------------------------------+
double iATR(string symbol, ENUM_TIMEFRAMES tf, int period, int shift)
{
   int handle = iATR(symbol, tf, period);
   double buffer[1];
   if(CopyBuffer(handle, 0, shift, 1, buffer) > 0)
   {
      IndicatorRelease(handle);
      return buffer[0];
   }
   IndicatorRelease(handle);
   return 0.0;
}

double iRSI(string symbol, ENUM_TIMEFRAMES tf, int period, ENUM_APPLIED_PRICE applied_price, int shift)
{
   int handle = iRSI(symbol, tf, period, applied_price);
   double buffer[1];
   if(CopyBuffer(handle, 0, shift, 1, buffer) > 0)
   {
      IndicatorRelease(handle);
      return buffer[0];
   }
   IndicatorRelease(handle);
   return 0.0;
}
//+------------------------------------------------------------------+
