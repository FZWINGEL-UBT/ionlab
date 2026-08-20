# -*- coding: utf-8 -*-
"""
Programm 2: Wartungsprogramm
- Startet eine EIS Messung mit definierten werten für eine Referenzmessung
- Daten sind in der --wartung_config.json-- anzupassen
- Beenden: CANCEL (sofort) oder BACK (zurück ins Menü).
Zweite version Version Original zahner_Wartung_1.py
"""

import time
import json
import os
import logging
import threading
from hardware.gpio_outputs import (
    relay_count, set_relay, all_relays_off, get_relay_name
)
from actions.thales_handler import ThalesHandler
logging.basicConfig(filename='program.log',format='%(asctime)s %(message)s', level=logging.DEBUG,filemode='a')
def program2(lcd, get_event):
    MESSUNG_TIMEOUT_SEKUNDEN = 300.0
    DEFAULT_CONFIG = {
        "IP": "10.10.10.4",
        "speicherOrt": "d:\\Zahner\\Data", 
        "filename": "Wartungsmessung",
        "Mode": "Pad4ModeVOLTAGE",
        "Ampl": 1.0,
        "bias": 0.0,
        "lowfreq": 0.1,
        "upperfreq": 1000.0,
        "MesperLT": 10,
        "StepsLT": 5,
        "MesPerGT": 20,
        "StepsGT": 10
    }
    datei = "wartung_config.json"
    
    # ==========================================
    # 1. ABFRAGE: Grunddaten laden?
    # ==========================================
    lcd.text("Grunddaten laden?", 1)
    lcd.text("SELECT=Bestätigen", 2)
    lcd.text("BACK=zurück", 3)
    lcd.text("", 4)

    tasterabfrage = True
    while tasterabfrage:
        ev = get_event(timeout=0.1) # Einmal abfragen und in 'ev' speichern
        if ev in ("BACK", "CANCEL"):
            return
        elif ev == "SELECT":
            tasterabfrage = False  

    # Konfiguration laden
    if not os.path.exists(datei):
        lcd.text("Keine Datei gef.", 1)
        lcd.text("default laden...", 2)
        lcd.text("", 3)
        time.sleep(2)  # 10 Sekunden sind sehr lang für den Nutzer, 2s reichen oft
        logging.info("Konfigurationsdatei fehlt. Nutze Standardwerte.")
        measurement_param = DEFAULT_CONFIG.copy()
    else:
        try:
            with open(datei, "r") as f:
                user_config = json.load(f)
                measurement_param = {}
                for key in DEFAULT_CONFIG:
                    if key in user_config:
                        measurement_param[key] = user_config[key]
                    else:
                        measurement_param[key] = DEFAULT_CONFIG[key]
            lcd.text("Datei geladen", 1)
            lcd.text("", 2)
            time.sleep(1)
        except (json.JSONDecodeError, IOError) as e:
            lcd.text("Ladefehler", 1)
            lcd.text("default laden...", 2)
            time.sleep(2)
            logging.warning(f"Fehler beim Laden der Konfiguration: {e}")
            measurement_param = DEFAULT_CONFIG.copy()

    # Thales initialisieren
    meinThales = ThalesHandler(measurement_param["IP"], measurement_param["speicherOrt"])                       
    meinThales.connect()
    
    # ==========================================
    # 2. ABFRAGE: Messung starten?
    # ==========================================
    lcd.text("Messung starten?", 1)
    lcd.text("SELECT=start", 2)
    lcd.text("BACK=zurück", 3)
    lcd.text("", 4)
    
    tasterabfrage = True # WICHTIG: Variable für die nächste Schleife zurücksetzen!
    while tasterabfrage:
        ev = get_event(timeout=0.1)
        if ev in ("BACK", "CANCEL"):
            meinThales.disconnect() # Verbindung trennen vor dem Verlassen!
            return
        elif ev == "SELECT":
            tasterabfrage = False 

    # Messungs-Ablauf
    watchdog = threading.Timer(MESSUNG_TIMEOUT_SEKUNDEN, meinThales.disconnect)
    watchdog.start()
    logging.info(f"Watchdog-Timer gestartet ({MESSUNG_TIMEOUT_SEKUNDEN}s)...")
    
    logging.info("Variablen werden verarbeitet.....")
    startMessung = meinThales.configure_measurement(measurement_param)
    
    watchdog.cancel() # Watchdog stoppen
    
    logging.info("Messung wird gestartet......")
    if startMessung:
        messungErfolgreich = meinThales.run_eis(measurement_param["filename"])
    else:
        logging.info("Messung wird nicht ausgeführt, da setzen nicht erfolgreich")
        
    logging.info("Verbindung wird beendet")
    meinThales.disconnect()

    # ==========================================
    # 3. ABFRAGE: Messung beendet
    # ==========================================
    lcd.text("Messung ENDE", 1)
    lcd.text("BACK=zurück", 2)
    lcd.text("", 3)
    lcd.text("", 4)
    
    tasterabfrage = True # Erneut zurücksetzen
    while tasterabfrage:
        ev = get_event(timeout=0.1)
        if ev in ("BACK", "CANCEL"):
            return
