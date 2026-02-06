
# -*- coding: utf-8 -*-
"""Zähler-Unterprogramm: UP/DOWN ändern, SELECT=Reset, BACK=Zurück."""

def sub_counter(lcd, get_event):
    count = 0
    while True:
        lcd.text(f"Zähler: {count:>6}", 1)
        lcd.text("UP/DOWN ändern",     2)
        lcd.text("SELECT = Reset",     3)
        lcd.text("BACK   = Zurück",    4)
        ev = get_event(timeout=0.4)
        if ev == "UP":
            count += 1
        elif ev == "DOWN":
            count -= 1
        elif ev == "SELECT":
            count = 0
        elif ev == "BACK":
            break
