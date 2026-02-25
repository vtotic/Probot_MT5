//+------------------------------------------------------------------+
//|                                                     MLModule.mqh |
//|                                                          ProBot  |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "ProBot"
#property link      "https://www.mql5.com"

class CMLModule
{
private:
   bool              m_enabled;
   bool              m_forecasting_enabled;
   string            m_data_path;
   
public:
                     CMLModule();
                    ~CMLModule();
   
   void              Init(bool enabled, bool forecasting, string data_path);
   
   bool              ExportFeaturesCSV(string symbol, double macd, double rsi, double atr, double bb_width);
   bool              ExecutePythonForecasting();
   int               ReadForecastingSignal(string symbol, double threshold=0.60);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CMLModule::CMLModule() : m_enabled(false), m_forecasting_enabled(false), m_data_path("ProBot_Data\\")
{
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CMLModule::~CMLModule()
{
}

//+------------------------------------------------------------------+
//| Init                                                             |
//+------------------------------------------------------------------+
void CMLModule::Init(bool enabled, bool forecasting, string data_path)
{
   m_enabled = enabled;
   m_forecasting_enabled = forecasting;
   m_data_path = data_path;
   
   if(m_enabled)
   {
      FolderCreate(m_data_path);
   }
}

//+------------------------------------------------------------------+
//| ExportFeaturesCSV                                                |
//+------------------------------------------------------------------+
bool CMLModule::ExportFeaturesCSV(string symbol, double macd, double rsi, double atr, double bb_width)
{
   if(!m_enabled || !m_forecasting_enabled) return true; // Pretend success if disabled
   
   string filename = m_data_path + symbol + "_features.csv";
   int handle = FileOpen(filename, FILE_WRITE|FILE_CSV|FILE_ANSI, ',');
   
   if(handle == INVALID_HANDLE)
   {
      Print("Failed to open features CSV for writing: ", filename);
      return false;
   }
   
   // Header
   FileWrite(handle, "Time", "MACD", "RSI", "ATR", "BB_Width");
   
   // Data
   FileWrite(handle, TimeToString(TimeCurrent()), DoubleToString(macd, 5), DoubleToString(rsi, 5), DoubleToString(atr, 5), DoubleToString(bb_width, 5));
   
   FileClose(handle);
   return true;
}

//+------------------------------------------------------------------+
//| ExecutePythonForecasting                                         |
//+------------------------------------------------------------------+
bool CMLModule::ExecutePythonForecasting()
{
   if(!m_enabled || !m_forecasting_enabled) return true;
   
   // In a real environment, we might use a shell execution if DLLs are allowed
   // e.g. ShellExecuteW(...) or call a local HTTP python server
   // For safety and portability without DLLs, we assume the python script is 
   // running independently on a loop monitoring the features.csv file.
   // This function is kept for structural completeness.
   
   return true;
}

//+------------------------------------------------------------------+
//| ReadForecastingSignal                                            |
//| Returns: 1 (BUY), -1 (SELL), 0 (NEUTRAL)                         |
//+------------------------------------------------------------------+
int CMLModule::ReadForecastingSignal(string symbol, double threshold)
{
   if(!m_enabled || !m_forecasting_enabled) return 0; // Neutral if disabled
   
   string filename = m_data_path + symbol + "_signals.csv";
   
   if(!FileIsExist(filename)) return 0; // No signal yet
   
   int handle = FileOpen(filename, FILE_READ|FILE_CSV|FILE_ANSI, ',');
   if(handle == INVALID_HANDLE) return 0;
   
   int count = 0;
   double prob_up = 0.0;
   double prob_down = 0.0;
   
   while(!FileIsEnding(handle) && count < 2) // Read at most 2 lines (header + data)
   {
      string time_str = FileReadString(handle);
      string up_str = FileReadString(handle);
      string down_str = FileReadString(handle);
      
      if(count == 1) // Data row
      {
         prob_up = StringToDouble(up_str);
         prob_down = StringToDouble(down_str);
      }
      count++;
   }
   
   FileClose(handle);
   
   if(prob_up >= threshold) return 1;    // Strong BUY
   if(prob_down >= threshold) return -1; // Strong SELL
   
   return 0; // Neutral
}
//+------------------------------------------------------------------+
