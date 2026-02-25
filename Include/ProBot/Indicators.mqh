//+------------------------------------------------------------------+
//|                                                   Indicators.mqh |
//|                                                          ProBot  |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "ProBot"
#property link      "https://www.mql5.com"

class CIndicators
{
private:
   int m_macd_handle_m15;
   int m_macd_handle_m5;
   int m_macd_handle_m1;
   
   int m_bb_handle_m15;
   int m_bb_handle_m5;
   int m_bb_handle_m1;
   
   string m_symbol;

public:
                     CIndicators();
                    ~CIndicators();
   
   bool              Init(string symbol, int macd_fast, int macd_slow, int macd_signal, int bb_length, double bb_dev);
   void              Deinit();
   
   // MACD Getters
   double            GetMACDMain(ENUM_TIMEFRAMES tf, int shift);
   double            GetMACDSignal(ENUM_TIMEFRAMES tf, int shift);
   
   // Bollinger Bands Getters
   double            GetBBUpper(ENUM_TIMEFRAMES tf, int shift);
   double            GetBBLower(ENUM_TIMEFRAMES tf, int shift);
   double            GetBBMiddle(ENUM_TIMEFRAMES tf, int shift);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CIndicators::CIndicators() : m_macd_handle_m15(INVALID_HANDLE),
                             m_macd_handle_m5(INVALID_HANDLE),
                             m_macd_handle_m1(INVALID_HANDLE),
                             m_bb_handle_m15(INVALID_HANDLE),
                             m_bb_handle_m5(INVALID_HANDLE),
                             m_bb_handle_m1(INVALID_HANDLE)
{
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CIndicators::~CIndicators()
{
   Deinit();
}

//+------------------------------------------------------------------+
//| Init                                                             |
//+------------------------------------------------------------------+
bool CIndicators::Init(string symbol, int macd_fast, int macd_slow, int macd_signal, int bb_length, double bb_dev)
{
   m_symbol = symbol;
   
   m_macd_handle_m15 = iMACD(m_symbol, PERIOD_M15, macd_fast, macd_slow, macd_signal, PRICE_CLOSE);
   m_macd_handle_m5  = iMACD(m_symbol, PERIOD_M5, macd_fast, macd_slow, macd_signal, PRICE_CLOSE);
   m_macd_handle_m1  = iMACD(m_symbol, PERIOD_M1, macd_fast, macd_slow, macd_signal, PRICE_CLOSE);
   
   m_bb_handle_m15 = iBands(m_symbol, PERIOD_M15, bb_length, 0, bb_dev, PRICE_CLOSE);
   m_bb_handle_m5  = iBands(m_symbol, PERIOD_M5, bb_length, 0, bb_dev, PRICE_CLOSE);
   m_bb_handle_m1  = iBands(m_symbol, PERIOD_M1, bb_length, 0, bb_dev, PRICE_CLOSE);
   
   if(m_macd_handle_m15 == INVALID_HANDLE || m_macd_handle_m5 == INVALID_HANDLE || m_macd_handle_m1 == INVALID_HANDLE ||
      m_bb_handle_m15 == INVALID_HANDLE || m_bb_handle_m5 == INVALID_HANDLE || m_bb_handle_m1 == INVALID_HANDLE)
   {
      Print("Failed to create indicator handles for symbol: ", m_symbol);
      return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| Deinit                                                           |
//+------------------------------------------------------------------+
void CIndicators::Deinit()
{
   if(m_macd_handle_m15 != INVALID_HANDLE) IndicatorRelease(m_macd_handle_m15);
   if(m_macd_handle_m5 != INVALID_HANDLE)  IndicatorRelease(m_macd_handle_m5);
   if(m_macd_handle_m1 != INVALID_HANDLE)  IndicatorRelease(m_macd_handle_m1);
   
   if(m_bb_handle_m15 != INVALID_HANDLE) IndicatorRelease(m_bb_handle_m15);
   if(m_bb_handle_m5 != INVALID_HANDLE)  IndicatorRelease(m_bb_handle_m5);
   if(m_bb_handle_m1 != INVALID_HANDLE)  IndicatorRelease(m_bb_handle_m1);
}

//+------------------------------------------------------------------+
//| Get MACD Main Line                                               |
//+------------------------------------------------------------------+
double CIndicators::GetMACDMain(ENUM_TIMEFRAMES tf, int shift)
{
   int handle = INVALID_HANDLE;
   if(tf == PERIOD_M15) handle = m_macd_handle_m15;
   else if(tf == PERIOD_M5) handle = m_macd_handle_m5;
   else if(tf == PERIOD_M1) handle = m_macd_handle_m1;
   
   if(handle == INVALID_HANDLE) return 0.0;
   
   double buffer[];
   ArraySetAsSeries(buffer, true);
   if(CopyBuffer(handle, 0, shift, 1, buffer) > 0)
      return buffer[0];
   return 0.0;
}

//+------------------------------------------------------------------+
//| Get MACD Signal Line                                             |
//+------------------------------------------------------------------+
double CIndicators::GetMACDSignal(ENUM_TIMEFRAMES tf, int shift)
{
   int handle = INVALID_HANDLE;
   if(tf == PERIOD_M15) handle = m_macd_handle_m15;
   else if(tf == PERIOD_M5) handle = m_macd_handle_m5;
   else if(tf == PERIOD_M1) handle = m_macd_handle_m1;
   
   if(handle == INVALID_HANDLE) return 0.0;
   
   double buffer[];
   ArraySetAsSeries(buffer, true);
   if(CopyBuffer(handle, 1, shift, 1, buffer) > 0)
      return buffer[0];
   return 0.0;
}

//+------------------------------------------------------------------+
//| Get BB Upper Line                                                |
//+------------------------------------------------------------------+
double CIndicators::GetBBUpper(ENUM_TIMEFRAMES tf, int shift)
{
   int handle = INVALID_HANDLE;
   if(tf == PERIOD_M15) handle = m_bb_handle_m15;
   else if(tf == PERIOD_M5) handle = m_bb_handle_m5;
   else if(tf == PERIOD_M1) handle = m_bb_handle_m1;
   
   if(handle == INVALID_HANDLE) return 0.0;
   
   double buffer[];
   ArraySetAsSeries(buffer, true);
   if(CopyBuffer(handle, 1, shift, 1, buffer) > 0)
      return buffer[0];
   return 0.0;
}

//+------------------------------------------------------------------+
//| Get BB Lower Line                                                |
//+------------------------------------------------------------------+
double CIndicators::GetBBLower(ENUM_TIMEFRAMES tf, int shift)
{
   int handle = INVALID_HANDLE;
   if(tf == PERIOD_M15) handle = m_bb_handle_m15;
   else if(tf == PERIOD_M5) handle = m_bb_handle_m5;
   else if(tf == PERIOD_M1) handle = m_bb_handle_m1;
   
   if(handle == INVALID_HANDLE) return 0.0;
   
   double buffer[];
   ArraySetAsSeries(buffer, true);
   if(CopyBuffer(handle, 2, shift, 1, buffer) > 0)
      return buffer[0];
   return 0.0;
}

//+------------------------------------------------------------------+
//| Get BB Middle Line                                               |
//+------------------------------------------------------------------+
double CIndicators::GetBBMiddle(ENUM_TIMEFRAMES tf, int shift)
{
   int handle = INVALID_HANDLE;
   if(tf == PERIOD_M15) handle = m_bb_handle_m15;
   else if(tf == PERIOD_M5) handle = m_bb_handle_m5;
   else if(tf == PERIOD_M1) handle = m_bb_handle_m1;
   
   if(handle == INVALID_HANDLE) return 0.0;
   
   double buffer[];
   ArraySetAsSeries(buffer, true);
   if(CopyBuffer(handle, 0, shift, 1, buffer) > 0)
      return buffer[0];
   return 0.0;
}
//+------------------------------------------------------------------+
