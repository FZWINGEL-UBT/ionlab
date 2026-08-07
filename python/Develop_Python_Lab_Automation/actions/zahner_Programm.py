

# actions/Zahner_Programm.py
# -*- coding: utf-8 -*-
"""
Zahner_Programm – nutzt Standard-IO (LCD, LEDs, Taster via get_event) und
einen *eigenen* Interrupt-Pin, der intern als 'Cancel' fungiert.
Keinerlei Anpassungen in config.py erforderlich.
"""

import time
#import RPi.GPIO as GPIO
from actions.zahner_core import  main_function
from hardware.gpio_outputs import led_count, set_led, all_leds_off

# LED1, LED2, LED3 -> 0-basiert (0,1,2). Bei 1-basiert bitte anpassen.
BOOT_LED_INDEX = (0, 1, 2)
def _prompt_pc_active(lcd, get_event):
    """Programmspezifische Abfrage: PC-Software aktiv? SELECT=OK, BACK/CANCEL=Abbruch."""
    lcd.clear()
    lcd.text("Programm start", 1)
    lcd.text("PC Software aktiv?", 2)
    lcd.text("Dann OK betätigen", 3)
    lcd.text("SELECT=OK  BACK<-", 4)
    while True:
        ev = get_event(timeout=0.2)
        if ev == "SELECT":
            return True
        if ev in ("BACK", "CANCEL"):
            return False
def _readData(lcd, get_event):
    """Programmspezifische Abfrage: PC-Software aktiv? SELECT=OK, BACK/CANCEL=Abbruch."""
    lcd.clear()
    lcd.text("Sollen alte Daten", 1)
    lcd.text("geladen werden ", 2)
    lcd.text("Dann OK betätigen", 3)
    lcd.text("SELECT=OK  BACK<-", 4)
    while True:
        ev = get_event(timeout=0.2)
        if ev == "SELECT":
            #Abfrage bezüglich sicher oder nicht...
            #Ausgabe des Datums zur Prüfung....
            return True
        if ev in ("BACK", "CANCEL"):
            return False

def zahner_Programm(lcd, get_event):
    # IO-Sicherheitszustand
    all_leds_off()

    # Boot-LEDs (optional): LED1/LED2 an, LED3 als Busy
    if led_count() >= 3:
        set_led(BOOT_LED_INDEX[1], True)   # LED2
        set_led(BOOT_LED_INDEX[2], True)   # LED3

    # ---- Eigener Interrupt als 'Cancel' (kein BTN_CANCEL, keine Config) ----
    ok = _prompt_pc_active(lcd, get_event)
    if not ok:
        all_leds_off()
        return
    
    while True:
        leseData=_readData(lcd, get_event)
        ergebnis=main_function(lcd, get_event, leseData)
        
        if ergebnis==1:
            lcd.clear()
            lcd.text("Ende nach Aufruf", 1)
            time.sleep(3)
            all_leds_off()
            return   