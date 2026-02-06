
# -*- coding: utf-8 -*-
"""Globale Aktion: Alles AUS (Relais + LEDs) mit Bestätigung."""

from hardware.gpio_outputs import all_relays_off, all_leds_off

def all_outputs_off(lcd, get_event):
    lcd.clear()
    lcd.text("ALLES AUS?", 1)
    lcd.text("SELECT=Ja",  2)
    lcd.text("BACK=Nein",  3)
    lcd.text("",           4)
    while True:
        ev = get_event(timeout=0.2)
        if ev == "SELECT":
            all_relays_off()
            all_leds_off()
            lcd.clear()
            lcd.text("Alles AUS gesetzt", 1)
            lcd.text("BACK=zurück",       2)
            # Warten auf BACK
            while True:
                if get_event(timeout=0.3) == "BACK":
                    return
        elif ev == "BACK":
            return
