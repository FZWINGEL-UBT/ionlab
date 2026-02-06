
# LED-Testprogramm: Schaltet LEDs und Kanäle einzeln
def run(display, input_handler, output_handler):
    names = list(output_handler.name_to_pin.keys())  # ["LED1", "LED2", ..., "CH8"]
    index = 0

    while True:
        display.clear()
        display.write_line(0, "LED-Test")
        display.write_line(1, f"Ausgang: {names[index]}")
        display.write_line(2, "ENTER=Toggle, UP/DOWN=Scroll")
        display.write_line(3, "LEFT=Zurück")

        key = input_handler.get_key()
        if key == "UP":
            index = (index - 1) % len(names)
        elif key == "DOWN":
            index = (index + 1) % len(names)
        elif key == "ENTER":
            # Toggle: Wenn HIGH -> LOW, sonst HIGH
            pin_name = names[index]
            # Einfacher Toggle: Wir lesen nicht den Zustand, sondern wechseln
            output_handler.set(pin_name)
        elif key == "LEFT":  # BACK wäre eine zusätzliche Taste, falls vorhanden
            break
