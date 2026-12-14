import os

import requests

import yfinance as yf

import pandas as pd

from datetime import datetime

TOKEN = os.getenv("BOT_TOKEN")

CHAT_ID = os.getenv("CHAT_ID")

BIST = [

    "THYAO", "ASELS", "TUPRS", "EREGL", "SISE",

    "AKBNK", "ISCTR", "YKBNK", "GARAN", "KCHOL",

    "SAHOL", "BIMAS", "TCELL", "FROTO", "TOASO",

    "ENKAI", "PETKM", "HEKTS", "SASA", "MIATK",

    "CWENE", "BIGEN", "OBAMS", "MOBTL", "DSTKF"

]

def telegram(mesaj):

    if not TOKEN or not CHAT_ID:

        print("Telegram ayarları eksik")

        return

    url = f"https://api.telegram.org/bot{TOKEN}/sendMessage"

    requests.post(url, data={

        "chat_id": CHAT_ID,

        "text": mesaj

    }, timeout=20)

def engulfing(df):

    if df is None or len(df) < 3:

        return None

    once = df.iloc[-3]

    son = df.iloc[-2]

    bullish = (

        once["Close"] < once["Open"] and

        son["Close"] > son["Open"] and

        son["Open"] <= once["Close"] and

        son["Close"] >= once["Open"]

    )

    bearish = (

        once["Close"] > once["Open"] and

        son["Close"] < son["Open"] and

        son["Open"] >= once["Close"] and

        son["Close"] <= once["Open"]

    )

    if bullish:

        return "🟢 BOĞA ENGULFING"

    if bearish:

        return "🔴 AYI ENGULFING"

    return None

def bist_tara():

    for hisse in BIST:

        try:

            df = yf.download(

                hisse + ".IS",

                period="10d",

                interval="1h",

                progress=False

            )

            if df.empty:

                continue

            sinyal = engulfing(df)

            if sinyal:

                telegram(

                    f"{sinyal}\n"

                    f"BIST: {hisse}\n"

                    f"Fiyat: {df['Close'].iloc[-2]}\n"

                    f"Saatlik grafik"

                )

        except Exception as e:

            print(hisse, e)

def binance_tara():

    url = "https://api.binance.com/api/v3/ticker/24hr"

    veriler = requests.get(url, timeout=30).json()

    pariteler = [

        x["symbol"] for x in veriler

        if x["symbol"].endswith("USDT")

        and float(x["quoteVolume"]) > 5000000

    ]

    for coin in pariteler:

        try:

            url = "https://api.binance.com/api/v3/klines"

            data = requests.get(

                url,

                params={

                    "symbol": coin,

                    "interval": "1h",

                    "limit": 5

                },

                timeout=15

            ).json()

            df = pd.DataFrame(data, columns=[

                "time", "Open", "High", "Low", "Close",

                "Volume", "close_time", "qav", "trades",

                "tbav", "tqav", "ignore"

            ])

            df["Open"] = df["Open"].astype(float)

            df["Close"] = df["Close"].astype(float)

            sinyal = engulfing(df)

            if sinyal:

                telegram(

                    f"{sinyal}\n"

                    f"BINANCE: {coin}\n"

                    f"Fiyat: {df['Close'].iloc[-2]}\n"

                    f"Saatlik grafik"

                )

        except Exception as e:

            print(coin, e)

if __name__ == "__main__":

    telegram("🤖 OnurBorsaBot taramaya başladı!")

    bist_tara()

    binance_tara()

    telegram("✅ Tarama tamamlandı.")
