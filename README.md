# ProBot MT5 - Professional Expert Advisor

ProBot MT5 es un Expert Advisor (EA) profesional en MQL5 diseñado para MetaTrader 5 y optimizado para el broker IC Markets. Construido con una arquitectura modular, está enfocado en el scalping multi-símbolo utilizando una estrategia Multi-Timeframe (MTF) e integra gestión de riesgo institucional.

## 🚀 Características Principales

- **Estrategia Multi-Timeframe (MTF)**: Análisis de la tendencia en M15, validación de setups en M5 y ejecución precisa en M1.
- **Scalping Multi-Símbolo**: Diseñado para operar simultáneamente en NAS100, SPX500, XAUUSD, XAGUSD, EURUSD y AUDUSD.
- **Indicadores Técnicos**: Utiliza MACD para confirmación de tendencia y Bollinger Bands para identificar volatilidad y puntos de entrada (mean reversion/breakouts).
- **Gestión de Riesgo Avanzada**: 
  - Cálculo automático de lotaje basado en monto fiat o porcentaje de riesgo de la cuenta.
  - Stop Loss (SL) y Take Profit (TP) dinámicos basados en la volatilidad.
  - Trailing Stop y Break-even automatizados.
- **Piramidación Avanzada (Scaling In)**: Capacidad para añadir posiciones ganadoras y gestionar múltiples operaciones simultáneas.
- **Notificaciones Avanzadas en Telegram**: 
  - Alertas instantáneas de: `Nueva Orden (Buy/Sell)`, `Toma de Ganancias (TP alcanzado)`, `Stop Loss activado`.
  - Reportes de modificaciones (movimiento de SL a breakeven, trailing stop).
  - Incluye capturas del profit actual/pérdida, símbolo, temporalidad y la razón detallada del cierre.
  - Alertas de errores críticos (falta de margen, desconexión de cuenta).
- **Registro Detallado (Logging)**: Sistema de logs comprensivo para auditoría de operaciones, rechazos y errores.
- **Arquitectura Modular**: Código estructurado en componentes separados (Riesgo, Indicadores, Notificaciones, Gestión de Trades) para facilitar el mantenimiento y la escalabilidad.
- **Preparado para Machine Learning (Opcional)**: Estructura base lista para integrar módulos de ML (ej. LightGBM) y predicción direccional utilizando Python.

## 📁 Estructura del Proyecto

```text
ProBot_MT5/
├── Experts/
│   └── ProBot.mq5              # Archivo principal del Expert Advisor
├── Include/
│   ├── ProBot/
│   │   ├── RiskManager.mqh     # Lógica de cálculo de lotes y gestión de capital
│   │   ├── Indicators.mqh      # Envoltorios para MACD, Bollinger Bands, etc.
│   │   ├── TradeManager.mqh    # Ejecución de órdenes, SL/TP dinámicos, Trailing Stop
│   │   ├── TelegramLogger.mqh  # Integración y envío de mensajes a Telegram API
│   │   └── MLComponent.mqh     # (Opcional) Funciones auxiliares para puente con Python/ML
├── Scripts/
│   └── SetupProBot.mq5         # (Opcional) Script para inicializar configuraciones o modelos
└── README.md                   # Esta documentación
```

## ⚙️ Instalación

1. **Clonar o Copiar el Repositorio**
   Copia el contenido de este repositorio en el directorio de datos de tu MetaTrader 5 (usualmente `C:\Users\[TuUsuario]\AppData\Roaming\MetaQuotes\Terminal\[ID_Terminal]\MQL5`).

2. **Ubicación de los Archivos**
   - Asegúrate de que `ProBot.mq5` esté en la carpeta `MQL5\Experts\`.
   - Asegúrate de que los archivos `.mqh` estén dentro de `MQL5\Include\ProBot\`.

3. **Compilación**
   - Abre MetaEditor (presiona F4 en MetaTrader 5).
   - Abre el archivo `Experts\ProBot.mq5`.
   - Presiona `F7` para compilar. Asegúrate de que no haya errores (0 errors, 0 warnings).

4. **Configuración de Telegram (Opcional pero recomendado)**
   Para habilitar las notificaciones de Telegram, necesitas permitir WebRequests hacia la API de Telegram.
   - En MetaTrader 5, ve a `Herramientas` -> `Opciones` (o presiona Ctrl+O).
   - Ve a la pestaña `Asesores Expertos`.
   - Marca la casilla "Permitir WebRequest para las URL listadas".
   - Añade la URL: `https://api.telegram.org`

## 🕹️ Uso y Parámetros

Arrastra el "ProBot" desde el panel de Navegador hacia el gráfico del símbolo deseado (ej., NAS100) en el marco de tiempo M1.

Aparecerá la ventana de propiedades donde puedes configurar:

- **Risk Setup**: Selecciona entre porcentaje de cuenta o monto fijo en dólares.
- **Risk Value**: El porcentaje o monto a arriesgar por trade.
- **Telegram Token**: El token de tu bot de Telegram obtenido vía BotFather.
- **Telegram Chat ID**: Tu ID de chat para recibir las alertas.
- **Indicadores**: Periodos y configuraciones para MACD y Bandas de Bollinger.
- **Gestión de Órdenes**: Parámetros para Trailing Stop, Pyramiding, etc.

## ⚠️ Advertencias y Riesgos

- **Prueba en Demo**: Siempre prueba exhaustivamente cualquier EA en una cuenta Demo antes de arriesgar capital real.
- **Mercados Volátiles**: Las estrategias de scalping son altamente sensibles a la latencia, el spread y el slippage. Usa un broker ECN o de bajo spread como IC Markets.
- **Responsabilidad**: Este software se proporciona "tal cual". El trading en mercados financieros conlleva un alto nivel de riesgo. No hay garantía de ganancias y puedes perder más de tu inversión inicial. Utilízalo bajo tu propia responsabilidad.
