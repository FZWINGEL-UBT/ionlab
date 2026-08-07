
# -*- coding: utf-8 -*-
# Angepasste Version der V1 zusätzliche Erweiterung mir HTML Anzeige
# lcd_menu_1.py
#
#
# -*- coding: utf-8 -*-
"""Menüklassen: MenuItem und MenuController für 20x4 LCD."""

from typing import Callable, List, Optional
from config import LCD_COLS, LCD_ROWS

# 1. HIER DEN IMPORT FÜR DAS WEB-LCD HINZUFÜGEN
from hardware.gpio_buttons import update_lcd_live_text

# Globaler Zwischenspeicher für alle 4 Zeilen der Fernbedienung
_web_lcd_lines = ["", "", "", ""]

class MenuItem:
    def __init__(self, title: str, action: Optional[Callable] = None, children: Optional[List['MenuItem']] = None):
        self.title = title
        self.action = action            # callable(lcd, get_event)
        self.children = children or []

    def is_leaf(self) -> bool:
        return len(self.children) == 0 and self.action is not None

class MenuController:
    def __init__(self, lcd, root: MenuItem):
        self.lcd = lcd
        self.root = root
        self.path = [root]
        self.selected = 0
        self.window_top = 0
        
        # 2. AUTOMATISCHE ERWEITERUNG DES LCD-OBJEKTS (Monkey Patching)
        # Wir klinken uns direkt in die '.text()'-Funktion deines Displays ein.
        # Dadurch fängt das Webinterface JEDEN Text ab – auch aus der zahner_core.py!
        if hasattr(lcd, 'text') and not hasattr(lcd, '_original_text'):
            lcd._original_text = lcd.text
            
            def hooked_text(text_str, row):
                # Ruf den echten Display-Treiber auf (damit die Hardware es anzeigt)
                lcd._original_text(text_str, row)


                if 1 <= row <= 4:
                    _web_lcd_lines[row - 1] = text_str
                    # Alle 4 Zeilen sauber getrennt mit Zeilenumbruch übertragen
                    combined = f"{_web_lcd_lines[0]}\n{_web_lcd_lines[1]}\n{_web_lcd_lines[2]}\n{_web_lcd_lines[3]}"
                    update_lcd_live_text(_web_lcd_lines, combined)

                
                ## Aktualisiere den Text für das Webinterface (Zeilen 1 bis 4)
                #if 1 <= row <= 4:
                #    _web_lcd_lines[row - 1] = text_str
                #    # Alle 4 Zeilen mit Zeilenumbruch an die HTML-Fernbedienung senden
                #    update_lcd_live_text(
                #        _web_lcd_lines[0], 
                #        f"{_web_lcd_lines[1]}\n{_web_lcd_lines[2]}\n{_web_lcd_lines[3]}"
                #    )
            
            # Ersetze die originale Funktion durch unsere erweiterte Version
            lcd.text = hooked_text

    def current_items(self):
        return self.path[-1].children

    def current_title(self):
        return self.path[-1].title

    def clamp_selection(self):
        items = self.current_items()
        n = len(items)
        if n == 0:
            self.selected = 0
            self.window_top = 0
            return
        if self.selected < 0:
            self.selected = 0
        elif self.selected >= n:
            self.selected = n - 1
        # Sichtfenster (LCD_ROWS Zeilen)
        if self.selected < self.window_top:
            self.window_top = self.selected
        elif self.selected >= self.window_top + LCD_ROWS:
            self.window_top = self.selected - (LCD_ROWS - 1)
        max_top = max(0, n - LCD_ROWS)
        if self.window_top > max_top:
            self.window_top = max_top

    def render(self):
        """Aktuelles Menü auf LCD zeichnen."""
        self.lcd.clear()
        items = self.current_items()
        n = len(items)

        for row in range(LCD_ROWS):
            idx = self.window_top + row
            if idx < n:
                prefix = ">" if idx == self.selected else " "
                title = items[idx].title
                line = (prefix + " " + title)[:LCD_COLS]
            else:
                # Header-Hinweis in erster Leerzeile
                line = ("> " + self.current_title())[:LCD_COLS] if row == 0 else ""
            self.lcd.text(line, row + 1)

    def go_down(self):
        self.selected += 1
        self.clamp_selection()
        self.render() # Wichtig: Damit die Selektion direkt neu gezeichnet wird

    def go_up(self):
        self.selected -= 1
        self.clamp_selection()
        self.render() # Wichtig: Damit die Selektion direkt neu gezeichnet wird

    def back(self):
        if len(self.path) > 1:
            self.path.pop()
            self.selected = 0
            self.window_top = 0
            self.render()

    def select(self, get_event):
        items = self.current_items()
        if not items:
            return
        item = items[self.selected]
        if item.is_leaf():
            if item.action:
                item.action(self.lcd, get_event)   # blockiert bis Unterprogramm beendet
            self.render()
        else:
            self.path.append(item)
            self.selected = 0
            self.window_top = 0
            self.render()
