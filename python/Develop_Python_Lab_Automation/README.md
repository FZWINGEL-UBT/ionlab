
# Raspberry Pi LCD Menüsystem – Dokumentation

Diese Dokumentation beschreibt Aufbau, Bedienung und Erweiterbarkeit des Menüsystems für ein 20×4-HD44780-LCD mit `rpi_lcd`, vier Tasten (UP/DOWN/SELECT/BACK) sowie 8 Relais- und 3 LED‑Ausgängen.

---

## Inhaltsverzeichnis
- [Überblick](#überblick)
- [Projektstruktur](#projektstruktur)
- [Installation & Start](#installation--start)
- [Konfiguration (`config.py`)](#konfiguration-configpy)
- [Menüstruktur (`menus.py`)](#menüstruktur-menupy)
- [Bedienung](#bedienung)
- [Hardware-Layer](#hardware-layer)
  - [Tasten (`hardware/gpio_buttons.py`)](#tasten-hardwaregpio_buttonspy)
  - [Ausgänge (`hardware/gpio_outputs.py`)](#ausgänge-hardwaregpio_outputspy)
- [UI-Layer (`ui/lcd_menu.py`)](#ui-layer-uilcd_menupy)
- [Actions (Unterprogramme)](#actions-unterprogramme)
  - [Info](#info)
  - [Zähler](#zähler)
  - [Stoppuhr](#stoppuhr)
  - [Backlight EIN/AUS](#backlight-einaus)
  - [Output Test – Relais](#output-test--relais)
  - [Output Test – LEDs](#output-test--leds)
  - [Alles AUS](#alles-aus)
  - [Relais – Sequenz-Test](#relais--sequenz-test)
- [Erweiterung: Eigene Actions & Parameter](#erweiterung-eigene-actions--parameter)
- [Fehlerbehebung & Tipps](#fehlerbehebung--tipps)
- [FAQ](#faq)

---

## Überblick
Das System trennt **Menü-Navigation**, **Hardware-Handling** und **Unterprogramme (Actions)**. Die Menüstruktur wird als **Baum aus `MenuItem`** definiert. Der `MenuController` rendert den aktuellen Menüteil auf dem LCD und ruft bei `SELECT` die passende **Action** mit den benötigten Ressourcen (`lcd`, `get_event`) auf.

**Kernprinzipien:**
- **Inversion of Control (IoC):** Der Controller steuert, *wann* Aktionen laufen; Actions kümmern sich um *was* und *wie* angezeigt wird.
- **Lose Kopplung:** Actions sind eigenständig; sie erhalten `lcd` und `get_event` vom Controller.
- **Erweiterbarkeit:** Neue Funktion = neue Datei in `actions/` + Eintrag in `menus.py`.

---

## Projektstruktur
```
raspi_menu/
├─ main.py                 # Startpunkt
├─ config.py               # Pins, Displaygröße, Entprellzeit
├─ menus.py                # Menübaum (hier anpassen)
├─ ui/
│  └─ lcd_menu.py          # MenuItem & MenuController (Anzeige/Navigation)
├─ hardware/
│  ├─ gpio_buttons.py      # Tasten (GPIO-Interrupts, Event-Queue)
│  └─ gpio_outputs.py      # Ausgänge (Relais/LED) inkl. all_on/off
└─ actions/
   ├─ info.py              # Info-Unterprogramm
   ├─ counter.py           # Zähler
   ├─ stopwatch.py         # Stoppuhr
   ├─ backlight.py         # Backlight EIN/AUS
   ├─ outputs_relays.py    # Relais: Einzeltest, Alle EIN/AUS, Sequenz-Test
   ├─ outputs_leds.py      # LEDs: Einzeltest
   └─ outputs_global.py    # Alles AUS (Relais + LEDs)
```

---

## Installation & Start
1. **Voraussetzungen** (auf dem Raspberry Pi):
   - Python 3
   - `RPi.GPIO` (vorinstalliert auf Raspberry Pi OS)
   - `rpi_lcd` (HD44780-Ansteuerung)
2. **Installieren** (falls nötig):
   ```bash
   pip3 install rpi-lcd
   ```
3. **Projekt starten**:
   ```bash
   python3 main.py
   ```

> Das Programm nutzt die **BCM-Pinbelegung**. Stelle sicher, dass die Verkabelung zu `config.py` passt.

---

## Konfiguration (`config.py`)
Hier stellst du zentrale Parameter ein:
- **LCD_COLS / LCD_ROWS:** `20` / `4`.
- **Tasten-Pins:** `BTN_UP`, `BTN_DOWN`, `BTN_SELECT`, `BTN_BACK` (BCM).
- **Entprellzeit:** `DEBOUNCE_MS` in ms.
- **Startzeit:** `START_SCREEN_SEC`.
- **Relais-Pins:** `RELAY_PINS` (Liste von BCM-Pins), **`RELAY_ACTIVE_LOW`** für Boards mit LOW=EIN.
- **LED-Pins:** `LED_PINS`, **`LED_ACTIVE_LOW`** (meist `False`).
- Optional **Namen**: `RELAY_NAMES`, `LED_NAMES`.

> **Hinweis:** Viele Relais-Boards sind *active-low*. Stelle `RELAY_ACTIVE_LOW=True` ein, damit **EIN = `GPIO.LOW`** gesetzt wird.

---

## Menüstruktur (`menus.py`)
Das Menü ist ein **Baum** aus `MenuItem(title, action=None, children=None)`.
- Ein `MenuItem` mit `children=[...]` ist ein **Untermenü**.
- Ein `MenuItem` mit `action=callable` ist ein **Menüpunkt** (Blatt), der eine Funktion startet.

Beispielauszug:
```python
from ui.lcd_menu import MenuItem
from actions.outputs_relays import output_test_relays, relays_all_on_action
from actions.outputs_leds import output_test_leds
from actions.outputs_global import all_outputs_off

root_menu = MenuItem("Hauptmenü", children=[
    MenuItem("Output Test", children=[
        MenuItem("Relais", children=[
            MenuItem("Einzeltest",       action=output_test_relays),
            MenuItem("Alle Relais EIN",  action=relays_all_on_action),
            # ...
        ]),
        MenuItem("LED", children=[
            MenuItem("Einzeltest", action=output_test_leds),
        ]),
        MenuItem("Alles AUS", action=all_outputs_off),
    ]),
])
```

Warum **keine Parameter** beim Aufruf nötig sind? → Der Controller übergibt **automatisch** `lcd` und `get_event` an jede Action: `action(self.lcd, get_event)`. Zusätzliche Parameter kannst du über **`functools.partial`**, **Closures** oder **Callables** (Klassen mit `__call__`) kapseln.

---

## Bedienung
- **UP/DOWN:** Auswahl im Menü bewegen.
- **SELECT:** Untermenü öffnen oder Action starten.
- **BACK:** zurück (oder Action beenden).

**Einzeltests (Relais/LED):**
- UP/DOWN: zwischen Kanälen bewegen
- SELECT: gewählten Ausgang toggeln (EIN/AUS)
- BACK: zurück
- **Dynamische Hilfe**: `SEL=Toggle  BACK<-` wird **nur angezeigt**, wenn die letzte Zeile frei ist (verhindert Überdeckung).

**Sequenz-Test (Relais):**
- SELECT: Start/Stop
- UP/DOWN: Schrittzeit ändern (50–2000 ms)
- BACK: beendet (setzt automatisch alle AUS)

**Alles AUS:**
- Sicherheitsabfrage → Relais & LEDs AUS

---

## Hardware-Layer

### Tasten (`hardware/gpio_buttons.py`)
- **Interrupt-basiert** mit `GPIO.add_event_detect(..., FALLING, bouncetime=DEBOUNCE_MS)`.
- Ereignisse gehen in eine **`collections.deque`** (O(1) Queue).
- `get_event(timeout=...)` liefert das **älteste** Event oder `None` nach Timeout.

Vorteile:
- Entkoppelung von Interrupt (Producer) und UI-Loop (Consumer).
- Performant: `append()`/`popleft()` in O(1).

### Ausgänge (`hardware/gpio_outputs.py`)
- Kapselt Relais/LED‑Pins und ihren **logischen Zustand** (True=EIN, False=AUS).
- Unterstützt **active-low** Boards.
- API:
  - **Relais:** `set_relay(i, on)`, `toggle_relay(i)`, `get_relay_state(i)`, `all_relays_on/off()`
  - **LEDs:** `set_led(i, on)`, `toggle_led(i)`, `get_led_state(i)`, `all_leds_on/off()`

---

## UI-Layer (`ui/lcd_menu.py`)
- **`MenuItem`**: Datenknoten mit `title`, `action`, `children`.
- **`MenuController`**: 
  - hält Navigationszustand (`path`, `selected`, `window_top`),
  - rendert den sichtbaren Bereich (bis zu 4 Zeilen),
  - reagiert auf UP/DOWN/SELECT/BACK,
  - ruft `action(lcd, get_event)` für Blätter auf.
- **Scrolling/Clamp**: stellt sicher, dass die selektierte Zeile im sichtbaren 4‑Zeilen‑Fenster bleibt.

---

## Actions (Unterprogramme)
Actions sind **callables** mit Signatur `action(lcd, get_event)`. Sie sind **modal**: Sie kontrollieren Anzeige und Tasten, bis sie mit `BACK` beendet werden, dann kehrt der Controller ins Menü zurück.

### Info
Ein einfacher Bildschirm mit „SELECT weiter / BACK zurück“.

### Zähler
UP/DOWN: Zähler ändern, SELECT: Reset, BACK: zurück.

### Stoppuhr
SELECT: Start/Stop, UP: Reset, BACK: zurück.

### Backlight EIN/AUS
Backlight schalten; Rückkehr per BACK.

### Output Test – Relais
Einzeltest: Toggle pro Kanal, dynamische Hilfe.

Zusatzaktionen:
- **Alle Relais EIN/AUS** (mit Bestätigung)
- **Sequenz-Test**: Kanal nacheinander EIN, Zeiten einstellbar.

### Output Test – LEDs
Einzeltest: Toggle pro Kanal.

### Alles AUS
Relais + LEDs mit Bestätigung komplett ausschalten.

---

## Erweiterung: Eigene Actions & Parameter
Du kannst Aktionen parametrisieren, ohne den Controller zu ändern:

**Mit `functools.partial`:**
```python
from functools import partial

def show_device(lcd, get_event, name):
    lcd.text(f"Gerät: {name}", 1)
    lcd.text("BACK=zurück",  2)
    while True:
        if get_event(timeout=0.3) == "BACK":
            break

MenuItem("Pumpe 1", action=partial(show_device, name="Pumpe 1"))
```

**Mit Closure:**
```python
def make_action(name):
    def action(lcd, get_event):
        lcd.text(f"Name: {name}", 1)
        while True:
            if get_event(timeout=0.3) == "BACK":
                break
    return action

MenuItem("Sensor A", action=make_action("Sensor A"))
```

**Mit Klasse (`__call__`):**
```python
class Calibrate:
    def __init__(self, sensor_id):
        self.sensor_id = sensor_id
    def __call__(self, lcd, get_event):
        lcd.text(f"Kalibriere {self.sensor_id}", 1)
        while True:
            if get_event(timeout=0.3) == "BACK":
                break

MenuItem("Kalibrieren", action=Calibrate(sensor_id=42))
```

---

## Fehlerbehebung & Tipps
- **Hilfezeile überdeckt Einträge:** Nutze die **dynamische Hilfe** (nur anzeigen, wenn letzte Zeile frei ist) oder reserviere Zeile 4 fix für Hilfe und zeige nur 3 Einträge.
- **Tasten reagieren doppelt/gar nicht:** Passe `DEBOUNCE_MS` an (z. B. 60–200 ms) und prüfe Pullups (`GPIO.PUD_UP`).
- **Relais schalten „falsch herum“:** Setze `RELAY_ACTIVE_LOW` korrekt.
- **LCD zeigt Kauderwelsch:** Stelle `LCD_COLS/LCD_ROWS` richtig ein; achte auf 20‑Zeichen‑Begrenzung (`[:20]`).
- **Sicherheitsabschaltung:** `cleanup_outputs()` setzt beim Beenden alle Ausgänge AUS.

---

## FAQ
**Warum keine Parameter beim Action-Aufruf?**  
Der Controller übergibt `lcd` und `get_event`. Weitere Parameter kapselst du in `partial`/Closure/Callable.

**Kann eine Action nebenläufig sein?**  
Actions sind bewusst *modal* (Block bis BACK). Für Nebenläufigkeit bräuchte man Threads oder Async – derzeit nicht vorgesehen, um Komplexität gering zu halten.

**Kann ich mehr als 4 Tasten nutzen (z. B. LEFT/RIGHT)?**  
Ja, über `gpio_buttons.py` und neue Events. Der Controller versteht dann zusätzliche Navigation.

**Kann ich die Anzeige lokalisieren?**  
Alle Texte sind im Code, du kannst sie frei anpassen.

**Wie speichere ich Zustände persistent?**  
Einfach über eine JSON-Datei im Projekt lesen/schreiben (z. B. für letzte Backlight‑Einstellung oder Output‑Zustände).

---

## Architekturdiagramm (ASCII)
```
[GPIO Buttons] -> (Interrupt) -> [_events deque] -> get_event() -> [MenuController]
                                                          |           |  
                                                          |           +-- render() auf LCD
                                                          |           +-- select(): action(lcd, get_event)
                                                          |
                                                      [Actions]
                                                      (modal, steuern Anzeige & Tasten)
                                                          |
                                                        [LCD]
                                                          |
                                                     [GPIO Outputs]
```

---

## Lizenz & Hinweise
Dieses Beispielprojekt ist Demo-Code. Prüfe Sicherheitsanforderungen deiner Hardware (Relaislast, Freilaufdioden, galvanische Trennung). Aktive‑Low‑Boards können bei Boot‑Zuständen kurz aktiv werden.

