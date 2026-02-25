//+------------------------------------------------------------------+
//|                                                 TradeManager.mqh |
//|                                                          ProBot  |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "ProBot"
#property link      "https://www.mql5.com"

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\SymbolInfo.mqh>

class CTradeManager
{
private:
   CTrade            m_trade;
   CPositionInfo     m_position;
   CSymbolInfo       m_symbol_info;
   
   ulong             m_magic;
   int               m_max_positions;
   bool              m_pyramiding;
   double            m_trailing_start_points;
   double            m_trailing_step_points;
   double            m_break_even_activation_points;
   double            m_break_even_lock_points;
   
public:
                     CTradeManager();
                    ~CTradeManager();
   
   void              Init(ulong magic, int max_positions, bool pyramiding, 
                          double trailing_start, double trailing_step, 
                          double break_even_activate, double break_even_lock);
   
   bool              OpenBuy(string symbol, double lot, double sl, double tp, string comment="");
   bool              OpenSell(string symbol, double lot, double sl, double tp, string comment="");
   
   int               PositionsCount(string symbol);
   bool              CanOpenNewPosition(string symbol, int signal_type);
   
   void              ManageTrailingStop(string symbol);
   void              ManageBreakEven(string symbol);
   
   void              CloseAllPositions(string symbol);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CTradeManager::CTradeManager() : m_magic(0),
                                 m_max_positions(1),
                                 m_pyramiding(false),
                                 m_trailing_start_points(50),
                                 m_trailing_step_points(10),
                                 m_break_even_activation_points(50),
                                 m_break_even_lock_points(10)
{
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CTradeManager::~CTradeManager()
{
}

//+------------------------------------------------------------------+
//| Init                                                             |
//+------------------------------------------------------------------+
void CTradeManager::Init(ulong magic, int max_positions, bool pyramiding, 
                         double trailing_start, double trailing_step, 
                         double break_even_activate, double break_even_lock)
{
   m_magic = magic;
   m_max_positions = max_positions;
   m_pyramiding = pyramiding;
   m_trailing_start_points = trailing_start;
   m_trailing_step_points = trailing_step;
   m_break_even_activation_points = break_even_activate;
   m_break_even_lock_points = break_even_lock;
   
   m_trade.SetExpertMagicNumber(m_magic);
}

//+------------------------------------------------------------------+
//| PositionsCount                                                   |
//+------------------------------------------------------------------+
int CTradeManager::PositionsCount(string symbol)
{
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(m_position.SelectByIndex(i))
      {
         if(m_position.Symbol() == symbol && m_position.Magic() == m_magic)
         {
            count++;
         }
      }
   }
   return count;
}

//+------------------------------------------------------------------+
//| CanOpenNewPosition                                               |
//+------------------------------------------------------------------+
bool CTradeManager::CanOpenNewPosition(string symbol, int signal_type)
{
   int current_positions = PositionsCount(symbol);
   
   if(current_positions == 0) return true;
   
   if(!m_pyramiding) return false;
   
   if(current_positions >= m_max_positions) return false;
   
   // Check if existing position is of the same type and in profit to pyramid
   bool can_pyramid = true;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(m_position.SelectByIndex(i))
      {
         if(m_position.Symbol() == symbol && m_position.Magic() == m_magic)
         {
            if(m_position.PositionType() != signal_type) 
            {
               can_pyramid = false; // Don't open buy if sell exists, hedging not supported in this simple logic unless on netting account
               break;
            }
            if(m_position.Profit() <= 0)
            {
               can_pyramid = false; // Only add to winning positions
               break;
            }
         }
      }
   }
   
   return can_pyramid;
}

//+------------------------------------------------------------------+
//| OpenBuy                                                          |
//+------------------------------------------------------------------+
bool CTradeManager::OpenBuy(string symbol, double lot, double sl, double tp, string comment="")
{
   m_symbol_info.Name(symbol);
   m_symbol_info.RefreshRates();
   double price = m_symbol_info.Ask();
   
   if(!CanOpenNewPosition(symbol, POSITION_TYPE_BUY)) return false;
   
   m_trade.PositionOpen(symbol, ORDER_TYPE_BUY, lot, price, sl, tp, comment);
   
   if(m_trade.ResultRetcode() == TRADE_RETCODE_DONE)
   {
      return true;
   }
   else
   {
      Print("OpenBuy Error: ", m_trade.ResultRetcode(), " - ", m_trade.ResultRetcodeDescription());
      return false;
   }
}

//+------------------------------------------------------------------+
//| OpenSell                                                         |
//+------------------------------------------------------------------+
bool CTradeManager::OpenSell(string symbol, double lot, double sl, double tp, string comment="")
{
   m_symbol_info.Name(symbol);
   m_symbol_info.RefreshRates();
   double price = m_symbol_info.Bid();
   
   if(!CanOpenNewPosition(symbol, POSITION_TYPE_SELL)) return false;
   
   m_trade.PositionOpen(symbol, ORDER_TYPE_SELL, lot, price, sl, tp, comment);
   
   if(m_trade.ResultRetcode() == TRADE_RETCODE_DONE)
   {
      return true;
   }
   else
   {
      Print("OpenSell Error: ", m_trade.ResultRetcode(), " - ", m_trade.ResultRetcodeDescription());
      return false;
   }
}

//+------------------------------------------------------------------+
//| ManageTrailingStop                                               |
//+------------------------------------------------------------------+
void CTradeManager::ManageTrailingStop(string symbol)
{
   if(m_trailing_start_points <= 0 || m_trailing_step_points <= 0) return;
   
   m_symbol_info.Name(symbol);
   m_symbol_info.RefreshRates();
   double point = m_symbol_info.Point();
   double stoplevel = SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL) * point;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(m_position.SelectByIndex(i))
      {
         if(m_position.Symbol() == symbol && m_position.Magic() == m_magic)
         {
            double current_price = m_position.PositionType() == POSITION_TYPE_BUY ? m_symbol_info.Bid() : m_symbol_info.Ask();
            double open_price = m_position.PriceOpen();
            double sl = m_position.StopLoss();
            double tp = m_position.TakeProfit();
            
            if(m_position.PositionType() == POSITION_TYPE_BUY)
            {
               if(current_price - open_price > m_trailing_start_points * point)
               {
                  double new_sl = NormalizeDouble(current_price - (m_trailing_start_points * point) + (m_trailing_step_points * point), m_symbol_info.Digits());
                  if(sl < new_sl && current_price - new_sl > stoplevel)
                  {
                     double new_tp = tp;
                     if(tp > 0)
                     {
                        double ref_price = (sl > 0) ? sl : open_price;
                        double sl_moved = new_sl - ref_price;
                        if(sl_moved > 0) new_tp = NormalizeDouble(tp + sl_moved, m_symbol_info.Digits());
                     }
                     m_trade.PositionModify(m_position.Ticket(), new_sl, new_tp);
                  }
               }
            }
            else if(m_position.PositionType() == POSITION_TYPE_SELL)
            {
               if(open_price - current_price > m_trailing_start_points * point)
               {
                  double new_sl = NormalizeDouble(current_price + (m_trailing_start_points * point) - (m_trailing_step_points * point), m_symbol_info.Digits());
                  if((sl > new_sl || sl == 0) && new_sl - current_price > stoplevel)
                  {
                     double new_tp = tp;
                     if(tp > 0)
                     {
                        double ref_price = (sl > 0) ? sl : open_price;
                        double sl_moved = ref_price - new_sl;
                        if(sl_moved > 0) new_tp = NormalizeDouble(tp - sl_moved, m_symbol_info.Digits());
                     }
                     m_trade.PositionModify(m_position.Ticket(), new_sl, new_tp);
                  }
               }
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| ManageBreakEven                                                  |
//+------------------------------------------------------------------+
void CTradeManager::ManageBreakEven(string symbol)
{
   if(m_break_even_activation_points <=0 || m_break_even_lock_points <= 0) return;
   
   m_symbol_info.Name(symbol);
   m_symbol_info.RefreshRates();
   double point = m_symbol_info.Point();
   double stoplevel = SymbolInfoInteger(symbol, SYMBOL_TRADE_STOPS_LEVEL) * point;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(m_position.SelectByIndex(i))
      {
         if(m_position.Symbol() == symbol && m_position.Magic() == m_magic)
         {
            double current_price = m_position.PositionType() == POSITION_TYPE_BUY ? m_symbol_info.Bid() : m_symbol_info.Ask();
            double open_price = m_position.PriceOpen();
            double sl = m_position.StopLoss();
            double tp = m_position.TakeProfit();
            
            if(m_position.PositionType() == POSITION_TYPE_BUY)
            {
               if(current_price - open_price >= m_break_even_activation_points * point)
               {
                  double new_sl = open_price + (m_break_even_lock_points * point);
                  if(sl < new_sl && current_price - new_sl > stoplevel)
                  {
                     m_trade.PositionModify(m_position.Ticket(), new_sl, tp);
                  }
               }
            }
            else if(m_position.PositionType() == POSITION_TYPE_SELL)
            {
               if(open_price - current_price >= m_break_even_activation_points * point)
               {
                  double new_sl = open_price - (m_break_even_lock_points * point);
                  if((sl > new_sl || sl == 0) && new_sl - current_price > stoplevel)
                  {
                     m_trade.PositionModify(m_position.Ticket(), new_sl, tp);
                  }
               }
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| CloseAllPositions                                                |
//+------------------------------------------------------------------+
void CTradeManager::CloseAllPositions(string symbol)
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(m_position.SelectByIndex(i))
      {
         if((m_position.Symbol() == symbol || symbol == "") && m_position.Magic() == m_magic)
         {
            m_trade.PositionClose(m_position.Ticket());
         }
      }
   }
}
//+------------------------------------------------------------------+
