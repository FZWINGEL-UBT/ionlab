
# -*- coding: utf-8 -*-
"""Menüstruktur: hier definierst du, welche Unterprogramme angeboten werden."""

from ui.lcd_menu import MenuItem
from actions.info import show_info
from actions.counter import sub_counter
from actions.stopwatch import sub_stopwatch
from actions.backlight import backlight_on, backlight_off
from actions.zahner_Programm import zahner_Programm
from actions.zahner_Wartung import program2

from actions.outputs_relays import (
    output_test_relays, relays_all_on_action,
    relays_all_off_action, relays_sequence_test
)

from actions.outputs_leds import output_test_leds
from actions.outputs_global import all_outputs_off

# Hauptmenü zusammenstellen
root_menu = MenuItem("Hauptmenü", children=[
    MenuItem("Info (Beispiel)", action=show_info),

    MenuItem("Zahna Programm", action=zahner_Programm),
    MenuItem("Zahna Wartung", action=program2),

    MenuItem("Output Test", children=[
        MenuItem("Relais", children=[
            MenuItem("Einzeltest",       action=output_test_relays),
            MenuItem("Alle Relais EIN",  action=relays_all_on_action),
            MenuItem("Alle Relais AUS",  action=relays_all_off_action),
            MenuItem("Sequenz-Test",     action=relays_sequence_test),
            MenuItem("LED",    action=output_test_leds),
        ]),    
        MenuItem("LED", children=[
            MenuItem("Einzeltest", action=output_test_leds),
            # Falls gewünscht, könnten wir hier analog "Alle LEDs EIN/AUS" ergänzen.
        ]),
        MenuItem("Alles AUS", action=all_outputs_off),
    ]),    
    #MenuItem("Output Test_2", children=[
    #    MenuItem("Relais", action=output_test_relays),
    #    MenuItem("LED",    action=output_test_leds),
    #]),

    MenuItem("Werkzeuge", children=[
        MenuItem("Zähler", action=sub_counter),
        MenuItem("Stoppuhr", action=sub_stopwatch),
    ]),
    MenuItem("Einstellungen", children=[
        MenuItem("Backlight EIN", action=backlight_on),
        MenuItem("Backlight AUS", action=backlight_off),
    ]),
])
