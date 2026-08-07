
# -*- coding: utf-8 -*-
"""Zentrale Konfiguration für Pins, Display und Entprellung."""

# LCD Größe
LCD_COLS = 20
LCD_ROWS = 4

# GPIO-Pins (BCM) für Tasten
BTN_UP = 4
BTN_DOWN = 23
BTN_SELECT = 18
BTN_BACK = 24
BTN_CANCEL = 12

# Entprellzeit in Millisekunden
DEBOUNCE_MS = 120

# Starttext-Anzeigezeit (Sekunden)
START_SCREEN_SEC = 1.5


# --- NEU: Ausgänge ---

# 8 Relais-Pins (BCM) – BEISPIEL! An deine Verkabelung anpassen.
RELAY_PINS = [15, 6, 13, 19, 26, 16, 20, 21]

# Names (optional – Anzeige im Menü)
RELAY_NAMES = [f"Relais {i+1}" for i in range(len(RELAY_PINS))]

# Viele Relais-Boards sind "active low": LOW=EIN, HIGH=AUS
RELAY_ACTIVE_LOW = False

# 3 LED-Pins (BCM) – BEISPIEL! Anpassen.
LED_PINS = [17, 27, 22]
LED_NAMES = [f"LED {i+1}" for i in range(len(LED_PINS))]

# LEDs meist "active high": HIGH=EIN, LOW=AUS
LED_ACTIVE_LOW = False

# Grundeinstellungen fuer Zahner kommunikation
'Geraete sind definiert von 1 bis 4'
Geraet= 1
IP= "10.10.4.30"
Speicher_Ort= "C:\\daten"
