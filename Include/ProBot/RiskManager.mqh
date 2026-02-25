//+------------------------------------------------------------------+
//|                                                  RiskManager.mqh |
//|                                                          ProBot  |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "ProBot"
#property link      "https://www.mql5.com"

class CRiskManager
{
private:
   double            m_risk_percent;
   double            m_fiat_risk;
   bool              m_use_fiat_risk;
   
   double            m_sl_points;
   double            m_tp_points;
   
public:
                     CRiskManager();
                    ~CRiskManager();
   
   void              Init(double risk_percent, double fiat_risk, bool use_fiat_risk, double sl_points, double tp_points);
   
   double            CalculateLotSize(string symbol, double sl_points_override=0);
   double            CalculateSLPrice(string symbol, double entry_price, int type, double sl_points_override=0);
   double            CalculateTPPrice(string symbol, double entry_price, int type, double tp_points_override=0);
   
   // Utility to check valid lot size
   double            NormalizeLot(string symbol, double calculated_lot);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CRiskManager::CRiskManager() : m_risk_percent(1.0),
                               m_fiat_risk(50.0),
                               m_use_fiat_risk(false),
                               m_sl_points(100),
                               m_tp_points(200)
{
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CRiskManager::~CRiskManager()
{
}

//+------------------------------------------------------------------+
//| Init                                                             |
//+------------------------------------------------------------------+
void CRiskManager::Init(double risk_percent, double fiat_risk, bool use_fiat_risk, double sl_points, double tp_points)
{
   m_risk_percent = risk_percent;
   m_fiat_risk = fiat_risk;
   m_use_fiat_risk = use_fiat_risk;
   m_sl_points = sl_points;
   m_tp_points = tp_points;
}

//+------------------------------------------------------------------+
//| CalculateLotSize                                                 |
//+------------------------------------------------------------------+
double CRiskManager::CalculateLotSize(string symbol, double sl_points_override)
{
   double tick_value = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
   double tick_size = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
   double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
   
   if(tick_value == 0 || tick_size == 0) return 0.01; // Fallback
   
   double sl = sl_points_override > 0 ? sl_points_override : m_sl_points;
   if(sl == 0) sl = 100; // avoid div 0
   
   double risk_amount = 0;
   if(m_use_fiat_risk)
   {
      risk_amount = m_fiat_risk;
   }
   else
   {
      double balance = AccountInfoDouble(ACCOUNT_BALANCE);
      risk_amount = balance * (m_risk_percent / 100.0);
   }
   
   // Formula: Lot = Risk Amount / (Ticks * TickValue)
   // Ticks = SL Points * Point / TickSize
   double ticks_in_sl = sl * point / tick_size;
   if (ticks_in_sl == 0) ticks_in_sl = 1;

   double calculated_lot = risk_amount / (ticks_in_sl * tick_value);
   
   return NormalizeLot(symbol, calculated_lot);
}

//+------------------------------------------------------------------+
//| NormalizeLot                                                     |
//+------------------------------------------------------------------+
double CRiskManager::NormalizeLot(string symbol, double calculated_lot)
{
   double min_lot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
   double max_lot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
   double step_lot = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
   
   if(calculated_lot < min_lot) calculated_lot = min_lot;
   if(calculated_lot > max_lot) calculated_lot = max_lot;
   
   calculated_lot = MathFloor(calculated_lot / step_lot) * step_lot;
   
   return calculated_lot;
}

//+------------------------------------------------------------------+
//| CalculateSLPrice                                                 |
//+------------------------------------------------------------------+
double CRiskManager::CalculateSLPrice(string symbol, double entry_price, int type, double sl_points_override)
{
   double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
   double sl = sl_points_override > 0 ? sl_points_override : m_sl_points;
   
   if(type == ORDER_TYPE_BUY)
   {
      return entry_price - (sl * point);
   }
   else if(type == ORDER_TYPE_SELL)
   {
      return entry_price + (sl * point);
   }
   return 0;
}

//+------------------------------------------------------------------+
//| CalculateTPPrice                                                 |
//+------------------------------------------------------------------+
double CRiskManager::CalculateTPPrice(string symbol, double entry_price, int type, double tp_points_override)
{
   double point = SymbolInfoDouble(symbol, SYMBOL_POINT);
   double tp = tp_points_override > 0 ? tp_points_override : m_tp_points;
   
   if(type == ORDER_TYPE_BUY)
   {
      return entry_price + (tp * point);
   }
   else if(type == ORDER_TYPE_SELL)
   {
      return entry_price - (tp * point);
   }
   return 0;
}
//+------------------------------------------------------------------+
