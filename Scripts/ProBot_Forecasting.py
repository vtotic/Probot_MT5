import os
import time
import pandas as pd
import numpy as np

# ProBot_Forecasting.py
# This script monitors the features.csv files exported by MT5 ProBot EA,
# computes a basic ML mockup probability > 60%, and writes it to signals.csv

MT5_DATA_DIR = os.path.join(os.environ.get('APPDATA', ''), 'MetaQuotes', 'Terminal', 'Common', 'Files', 'ProBot_Data')
# Note: In MT5, files are usually in TerminalDataFolder/MQL5/Files or Common/Files.
# We'll use a mocked path for this scaffolding implementation.
if not os.path.exists(MT5_DATA_DIR):
    try:
        os.makedirs(MT5_DATA_DIR, exist_ok=True)
    except:
        MT5_DATA_DIR = "./ProBot_Data" # Fallback to local
        os.makedirs(MT5_DATA_DIR, exist_ok=True)

print(f"[{time.strftime('%Y-%m-%d %H:%M:%S')}] Python Forecasting Service Started.")
print(f"Monitoring directory: {MT5_DATA_DIR}")

def process_features(symbol):
    features_file = os.path.join(MT5_DATA_DIR, f"{symbol}_features.csv")
    signals_file = os.path.join(MT5_DATA_DIR, f"{symbol}_signals.csv")
    
    if os.path.exists(features_file):
        try:
            df = pd.read_csv(features_file)
            if len(df) > 0:
                macd = df['MACD'].iloc[-1]
                rsi = df['RSI'].iloc[-1]
                
                # Mock ML Logic - generate probabilities based on simple MACD/RSI conditions
                # Real ML model would use `model.predict_proba(features)`
                prob_up = 0.5
                prob_down = 0.5
                
                if macd > 0 and rsi > 50:
                    prob_up = 0.65 + (np.random.random() * 0.2) # Random > 60%
                    prob_down = 1.0 - prob_up
                elif macd < 0 and rsi < 50:
                    prob_down = 0.65 + (np.random.random() * 0.2) # Random > 60%
                    prob_up = 1.0 - prob_down
                
                # Write Signal
                with open(signals_file, 'w') as f:
                    f.write("Time,Prob_Up,Prob_Down\n")
                    f.write(f"{df['Time'].iloc[-1]},{prob_up:.4f},{prob_down:.4f}\n")
                
                # print(f"[{time.strftime('%H:%M:%S')}] {symbol} - Calculated Prob_Up: {prob_up:.2%} Prob_Down: {prob_down:.2%}")
                
                # Clean up features to avoid reprocessing
                os.remove(features_file)
        except Exception as e:
            print(f"Error processing {symbol}: {e}")

symbols_to_monitor = ["NAS100", "SPX500", "XAUUSD", "XAGUSD", "USDEUR", "USDAUD"]

try:
    while True:
        for symbol in symbols_to_monitor:
            process_features(symbol)
        time.sleep(1) # Poll every 1 second
except KeyboardInterrupt:
    print("Python Forecasting Service Stopped.")
