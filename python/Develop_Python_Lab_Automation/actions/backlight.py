
# -*- coding: utf-8 -*-
"""Backlight EIN/AUS – einfache Unterprogramme."""

def backlight_on(lcd, get_event):
    lcd.backlight(True)
    lcd.text("Backlight: EIN", 1)
    lcd.text("Drücke BACK...", 2)
    lcd.text("",               3)
    lcd.text("",               4)
    while True:
        ev = get_event(timeout=0.5)
        if ev == "BACK":
            break

def backlight_off(lcd, get_event):
    lcd.backlight(False)
    # Display ist aus – wir warten auf BACK „blind“.
    while True:
        ev = get_event(timeout=0.5)
        if ev == "BACK":
            break
