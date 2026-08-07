
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Startpunkt: LCD initialisieren, GPIO setzen, Menü-Loop ausführen."""

import time
from rpi_lcd import LCD

from config import START_SCREEN_SEC
from hardware.gpio_buttons import setup_gpio, cleanup_gpio, get_event
from hardware.gpio_outputs import setup_outputs, cleanup_outputs  # NEU
from ui.lcd_menu import MenuController
from menus import root_menu

def cleanup_lcd(lcd):
    try:
        lcd.clear()
        # lcd.backlight(False)  # optional
    except Exception:
        pass

def main():
    lcd = LCD()         # rpi_lcd – du hast es bereits getestet
    setup_gpio()
    setup_outputs()  # NEU: Ausgänge initialisieren

    # Startscreen
    lcd.text("Raspberry Pi Menü", 1)
    lcd.text("UP/DOWN   bewegen", 2)
    lcd.text("SELECT    öffnen",  3)
    lcd.text("BACK      zurück",  4)
    time.sleep(START_SCREEN_SEC)

    controller = MenuController(lcd, root_menu)
    controller.render()

    try:
        while True:
            ev = get_event(timeout=0.2)
            if ev == "UP":
                controller.go_up()
                controller.render()
            elif ev == "DOWN":
                controller.go_down()
                controller.render()
            elif ev == "SELECT":
                controller.select(get_event)
            elif ev == "BACK":
                controller.back()
                controller.render()
            elif ev == "CANCEL":
                pass
            # Kein Event -> einfach weiter
    except KeyboardInterrupt:
        pass
    finally:
        cleanup_lcd(lcd)
        cleanup_outputs()  # NEU
        cleanup_gpio()

if __name__ == "__main__":
    main()
