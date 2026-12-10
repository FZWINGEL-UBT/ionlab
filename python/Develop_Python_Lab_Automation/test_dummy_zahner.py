# -*- coding: utf-8 -*-
"""Eigenständiges Testskript für eine Zahner-EIS-Messung an der Dummy-Zelle.

Gedacht für den Labor-PC mit der bestehenden Umgebung ``C:\\Users\\Labor_PC\\can``
(Python 3.11.2, ohne zusätzliche Pakete) über ``ThalesHandler``.
"""

import argparse
import json
import logging
import shutil
import sys
import time
from pathlib import Path

# Stellt sicher, dass `actions.thales_handler` unabhängig vom Arbeitsverzeichnis importierbar ist.
APP_DIR = Path(__file__).resolve().parent
if str(APP_DIR) not in sys.path:
    sys.path.insert(0, str(APP_DIR))


DEFAULT_PARAMS = {
    "IP": "10.10.10.30",
    "speicherOrt": "d:\\Zahner\\Data",
    "filename": "dummy_test",
    "Mode": "POTMODE_POTENTIOSTATIC",
    "Pad": None,
    "Ampl": 0.01,
    "bias": 0.0,
    "lowfreq": 0.1,
    "upperfreq": 100000.0,
    "MesperLT": 10,
    "StepsLT": 5,
    "MesPerGT": 20,
    "StepsGT": 10,
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Testet eine EIS-Messung an der Dummy-Zelle über ThalesHandler."
    )
    parser.add_argument(
        "--config",
        type=Path,
        default=None,
        help="Optionale JSON-Konfigurationsdatei als Basis (z. B. wartung_config.json).",
    )
    parser.add_argument("--ip", default=None, help="IP des Remote-PCs mit Thales (Standard: 10.10.10.30).")
    parser.add_argument(
        "--storage-path",
        default=None,
        help="Zielordner auf dem Remote-PC (Standard: d:\\Zahner\\Data). Muss dort existieren.",
    )
    parser.add_argument("--filename", default=None, help="Basis-Dateiname auf dem Remote-PC.")
    parser.add_argument(
        "--mode",
        choices=["POTMODE_GALVANOSTATIC", "POTMODE_POTENTIOSTATIC", "POTMODE_PSEUDOGALVANOSTATIC"],
        default=None,
        help="Potentiostat-Modus.",
    )
    parser.add_argument(
        "--pad",
        choices=["none", "Pad4ModeVOLTAGE", "Pad4ModeCURRENT"],
        default=None,
        help="PAD4-Modus ('none' deaktiviert PAD4-Kanäle).",
    )
    parser.add_argument("--ampl", type=float, default=None, help="Anregungsamplitude (Einheit je nach Modus).")
    parser.add_argument("--bias", type=float, default=None, help="DC-Bias-Strom.")
    parser.add_argument("--lowfreq", type=float, default=None, help="Untere Frequenzgrenze in Hz.")
    parser.add_argument("--upperfreq", type=float, default=None, help="Obere/Start-Frequenz in Hz.")
    parser.add_argument("--mesper-lt", type=int, default=None, help="Periodenanzahl unterhalb Grenzfrequenz.")
    parser.add_argument("--steps-lt", type=int, default=None, help="Schritte/Dekade unterhalb Grenzfrequenz.")
    parser.add_argument("--mesper-gt", type=int, default=None, help="Periodenanzahl oberhalb Grenzfrequenz.")
    parser.add_argument("--steps-gt", type=int, default=None, help="Schritte/Dekade oberhalb Grenzfrequenz.")
    parser.add_argument(
        "--copy-from",
        type=Path,
        default=None,
        help="Optionaler Netzwerkpfad zum Remote-Ausgabeordner (z. B. \\\\10.10.10.30\\ZahnerData), um neue .ism-Dateien danach lokal zu kopieren.",
    )
    parser.add_argument(
        "--local-dir",
        type=Path,
        default=APP_DIR / "messdaten",
        help="Lokaler Zielordner für kopierte .ism-Dateien (Standard: ./messdaten).",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Gibt nur die verwendeten Parameter aus, ohne eine Thales-Verbindung aufzubauen.",
    )
    return parser.parse_args()


def build_params(args: argparse.Namespace) -> dict:
    params = dict(DEFAULT_PARAMS)
    if args.config is not None:
        with open(args.config, "r", encoding="utf-8") as handle:
            loaded = json.load(handle)
        for key in DEFAULT_PARAMS:
            if key in loaded:
                params[key] = loaded[key]

    overrides = {
        "IP": args.ip,
        "speicherOrt": args.storage_path,
        "filename": args.filename,
        "Mode": args.mode,
        "Ampl": args.ampl,
        "bias": args.bias,
        "lowfreq": args.lowfreq,
        "upperfreq": args.upperfreq,
        "MesperLT": args.mesper_lt,
        "StepsLT": args.steps_lt,
        "MesPerGT": args.mesper_gt,
        "StepsGT": args.steps_gt,
    }
    for key, value in overrides.items():
        if value is not None:
            params[key] = value

    if args.pad is not None:
        params["Pad"] = None if args.pad == "none" else args.pad

    return params


def copy_new_ism_files(source_dir: Path, dest_dir: Path, started_at: float) -> list[Path]:
    """Kopiert nach Messstart entstandene .ism-Dateien vom Remote-Share lokal."""
    if not source_dir.exists():
        print(f"WARNUNG: Netzwerkpfad nicht erreichbar: {source_dir}")
        return []

    dest_dir.mkdir(parents=True, exist_ok=True)
    copied = []
    # 5 s Puffer gegen leichte Uhrabweichungen zwischen Labor-PC und Remote-PC
    cutoff = started_at - 5.0
    for ism_file in sorted(source_dir.glob("*.ism")):
        if ism_file.stat().st_mtime >= cutoff:
            target = dest_dir / ism_file.name
            shutil.copy2(ism_file, target)
            copied.append(target)
    return copied


def run_test(params: dict, dry_run: bool = False, copy_from: Path | None = None, local_dir: Path | None = None) -> int:
    print("Verwendete Messparameter:")
    print(json.dumps(params, indent=2))

    if dry_run:
        print("Dry-Run aktiv: Keine Verbindung zu Thales aufgebaut.")
        return 0

    from actions.thales_handler import ThalesHandler

    handler = ThalesHandler(ip=params["IP"], storage_path=params["speicherOrt"])
    connected = False
    try:
        print(f"Verbinde mit Thales auf {params['IP']} (inkl. calibrateOffsets)...")
        connected = handler.connect()
        if not connected:
            print("FEHLER: Verbindung zu Thales oder calibrateOffsets() fehlgeschlagen.")
            return 1

        print("Konfiguriere EIS-Messung...")
        if not handler.configure_measurement(params):
            print("FEHLER: Messparameter konnten nicht gesetzt werden.")
            return 1

        started_at = time.time()
        print(f"Starte EIS-Messung (Dateiname: {params['filename']})...")
        if not handler.run_eis(params["filename"]):
            print("FEHLER: EIS-Messung fehlgeschlagen.")
            return 1

        print(f"Messung abgeschlossen. Ergebnis liegt auf {params['IP']} unter {params['speicherOrt']}.")
        if copy_from is not None and local_dir is not None:
            copied = copy_new_ism_files(copy_from, local_dir, started_at)
            if copied:
                for path in copied:
                    print(f"Lokal kopiert: {path}")
            else:
                print(f"WARNUNG: Keine neuen .ism-Dateien in {copy_from} gefunden.")
        return 0
    finally:
        if connected:
            print("Trenne Verbindung zu Thales...")
            handler.disconnect()


def main() -> int:
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )
    args = parse_args()
    params = build_params(args)
    return run_test(params, dry_run=args.dry_run, copy_from=args.copy_from, local_dir=args.local_dir)


if __name__ == "__main__":
    raise SystemExit(main())
