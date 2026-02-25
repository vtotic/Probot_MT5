//+------------------------------------------------------------------+
//|                                                     Telegram.mqh |
//|                                                          ProBot  |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "ProBot"
#property link      "https://www.mql5.com"

class CTelegram
{
private:
   string            m_bot_token;
   string            m_chat_id;
   bool              m_enabled;
   
   string            URLEncode(string str);

public:
                     CTelegram();
                    ~CTelegram();
   
   void              Init(string bot_token, string chat_id, bool enabled);
   bool              SendMessage(string text);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CTelegram::CTelegram() : m_enabled(false)
{
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CTelegram::~CTelegram()
{
}

//+------------------------------------------------------------------+
//| Init                                                             |
//+------------------------------------------------------------------+
void CTelegram::Init(string bot_token, string chat_id, bool enabled)
{
   m_bot_token = bot_token;
   m_chat_id   = chat_id;
   m_enabled   = enabled;
}

//+------------------------------------------------------------------+
//| SendMessage                                                      |
//+------------------------------------------------------------------+
bool CTelegram::SendMessage(string text)
{
   if(!m_enabled || m_bot_token == "" || m_chat_id == "") return false;
   
   string url = "https://api.telegram.org/bot" + m_bot_token + "/sendMessage";
   string headers = "Content-Type: application/x-www-form-urlencoded\r\n";
   
   string msg = "chat_id=" + m_chat_id + "&text=" + URLEncode(text) + "&parse_mode=HTML";
   
   char post[], result[];
   int size = StringToCharArray(msg, post, 0, WHOLE_ARRAY, CP_UTF8);
   if(size > 0) ArrayResize(post, size - 1); // ¡OJO AQUÍ! Elimina el caracter nulo \0 del final
   
   string result_headers;
   int res = WebRequest("POST", url, headers, 5000, post, result, result_headers);
   
   if(res == 200)
   {
      return true;
   }
   else
   {
      Print("Telegram Error: Code ", res, " Data: ", CharArrayToString(result));
      return false;
   }
}

//+------------------------------------------------------------------+
//| URLEncode                                                        |
//+------------------------------------------------------------------+
string CTelegram::URLEncode(string str)
{
   string out = "";
   uchar bytes[];
   int len = StringToCharArray(str, bytes, 0, WHOLE_ARRAY, CP_UTF8);
   for(int i = 0; i < len - 1; i++) // len includes the null terminator
   {
      uchar c = bytes[i];
      if((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '~')
      {
         out += StringFormat("%c", c);
      }
      else if(c == ' ')
      {
         out += "+";
      }
      else
      {
         out += StringFormat("%%%02X", c);
      }
   }
   return out;
}
//+------------------------------------------------------------------+
