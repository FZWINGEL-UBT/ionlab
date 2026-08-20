# -*- coding: utf-8 -*-
# Angepasste Version der V1 zusätzliche Erweiterung mir HTML Anzeige
# Ausbessern der bedienung am Gerät. hier bibt es bei der Vorgängerversion eine Problem
# lcd_menu_3.py
#
#
"""Menüklassen: MenuItem und MenuController für 20x4 LCD."""

import threading
import time
from typing import Callable, List, Optional
from config import LCD_COLS, LCD_ROWS

# Import für das Web-LCD
from hardware.gpio_buttons import update_lcd_live_text

# Ein Thread-Lock verhindert, dass Display-Aktualisierungen das Programm zum Absturz bringen
_lcd_lock = threading.Lock()
_web_lcd_lines = ["", "", "", ""]

# Zeitstempel für die Drosselung des Web-Updates (Rate Limiting)
_last_web_update_time = 0.0
_WEB_UPDATE_INTERVAL = 0.05  # Maximal alle 50ms ein Update ans Web senden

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
        
        # AUTOMATISCHE ERWEITERUNG DES LCD-OBJEKTS (Monkey Patching)
        if hasattr(lcd, 'text') and not hasattr(lcd, '_original_text'):
            lcd._original_text = lcd.text
            
            def hooked_text(text_str, row):
                global _last_web_update_time
                
                # 1. Sicherstellen, dass die Hardware die Anzeige immer fehlerfrei aufbaut
                try:
                    lcd._original_text(text_str, row)
                except Exception as e:
                    print(f"[LCD-Hardware-Fehler]: {e}")

                # 2. Text zeilensicher für das Webinterface im Cache speichern
                if 1 <= row <= 4:
                    with _lcd_lock:
                        _web_lcd_lines[row - 1] = str(text_str)
                        lines_snapshot = list(_web_lcd_lines)
                    
                    # 3. Rate-Limiting: Nur updaten, wenn das letzte Update länger als 50ms her ist
                    # ODER wenn es die letzte Zeile (Zeile 4) ist, um Vollständigkeit zu garantieren.
                    current_time = time.time()
                    if (current_time - _last_web_update_time >= _WEB_UPDATE_INTERVAL) or (row == 4):
                        _last_web_update_time = current_time
                        combined = "\n".join(lines_snapshot)
                        update_lcd_live_text(lines_snapshot, combined_text=combined)
            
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
        """Aktuelles Menü auf LCD zeichnen (optimiert ohne clear)."""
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
            
            # Fülle die Zeile mit Leerzeichen auf LCD_COLS auf, um Reste alten Textes zu löschen ("Smart Padding")
            line = line.ljust(LCD_COLS)
            
            # Schreibt direkt auf das Display (Löst automatisch den gedrosselten Hook aus)
            self.lcd.text(line, row + 1)

    def go_down(self):
        self.selected += 1
        self.clamp_selection()
        self.render()

    def go_up(self):
        self.selected -= 1
        self.clamp_selection()
        self.render()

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
