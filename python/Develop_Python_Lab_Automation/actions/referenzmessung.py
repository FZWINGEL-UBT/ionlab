# -*- coding: utf-8 -*-
"""Referenzmessung: Spektrum bewerten und Nachweis speichern.

Läuft auf dem PC ohne GPIO, LCD oder Thales. Eine erfolgreiche EIS-Funktion
allein gilt nicht als Nachweis; das Spektrum muss vorliegen und dem Lauf
zugeordnet sein.

Spektrum-JSON:
    frequencies_hz, z_real_ohm, z_imag_ohm (gleich lang)

Referenz-JSON:
    frequencies_hz, z_mag_ohm, phase_deg; optional dummy_cell_id und
    limits: {mag_rel, phase_deg}. Ohne limits kein Bestanden/Fail.

PC-Aufruf aus diesem Ordner:
    python actions/referenzmessung.py --spectrum spektrum.json --out referenz_ergebnisse --channel 1
"""

from __future__ import annotations

import json
import math
import os
from datetime import datetime, timezone

OUTCOME_PASS = "pass"
OUTCOME_FAIL = "fail"
OUTCOME_REFERENCE_MISSING = "reference_missing"
OUTCOME_ERROR = "error"
OUTCOME_ABORTED = "aborted"

_LCD_TEXT = {
    OUTCOME_PASS: "Ergebnis: OK",
    OUTCOME_FAIL: "Nicht bestanden",
    OUTCOME_REFERENCE_MISSING: "Referenz fehlt",
    OUTCOME_ERROR: "Messung fehlerhaft",
    OUTCOME_ABORTED: "Abgebrochen",
}


_SETTING_KEYS = (
    "IP",
    "speicherOrt",
    "filename",
    "Mode",
    "Pad",
    "Ampl",
    "bias",
    "lowfreq",
    "upperfreq",
    "MesperLT",
    "StepsLT",
    "MesPerGT",
    "StepsGT",
)


def load_run_config(path):
    """Liest Wartungskonfiguration inklusive optionaler Referenzfelder."""
    with open(path, "r", encoding="utf-8") as handle:
        data = json.load(handle)
    settings = {}
    for key in _SETTING_KEYS:
        if key in data:
            settings[key] = data[key]
    dummy = data.get("dummy_cell_id") or None
    reference_path = data.get("reference_path") or None
    return {
        "dummy_cell_id": dummy,
        "reference_path": reference_path,
        "evidence_dir": data.get("evidence_dir") or "referenz_ergebnisse",
        "limits": data.get("limits"),
        "settings": settings,
    }


def load_spectrum(path):
    with open(path, "r", encoding="utf-8") as handle:
        return json.load(handle)


def evaluate_from_files(
    spectrum_path,
    output_dir,
    channel=None,
    dummy_cell_id=None,
    settings=None,
    reference_path=None,
    aborted=False,
):
    """Bewertet eine gespeicherte Spektrumdatei und schreibt den Nachweis."""
    spectrum = load_spectrum(spectrum_path)
    reference = load_reference(reference_path) if reference_path else None
    result = evaluate_run(
        spectrum=spectrum,
        channel=channel,
        dummy_cell_id=dummy_cell_id,
        settings=settings,
        reference=reference,
        aborted=aborted,
    )
    return save_evidence(result, output_dir)


def load_reference(path):
    """Liest eine Referenzdatei. Fehlende Datei ergibt None."""
    if not path or not os.path.isfile(path):
        return None
    with open(path, "r", encoding="utf-8") as handle:
        return json.load(handle)


def evaluate_run(
    spectrum=None,
    channel=None,
    dummy_cell_id=None,
    settings=None,
    reference=None,
    previous_spectrum=None,
    aborted=False,
    error_message=None,
):
    """Bewertet einen Messlauf und liefert ein Nachweis-Dictionary.

    previous_spectrum allein begründet kein Bestanden.
    """
    del previous_spectrum  # Wiederholbarkeit ist kein Genauigkeitsnachweis.
    timestamp = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    settings = dict(settings) if settings else {}
    limits = None
    if isinstance(reference, dict):
        limits = reference.get("limits")
        if dummy_cell_id is None:
            dummy_cell_id = reference.get("dummy_cell_id")

    record = {
        "timestamp": timestamp,
        "channel": channel,
        "dummy_cell_id": dummy_cell_id,
        "settings": settings,
        "spectrum": spectrum,
        "reference": reference,
        "limits": limits,
        "deviations": [],
        "outcome": OUTCOME_ERROR,
        "error": None,
        "aborted": bool(aborted),
    }

    if aborted:
        record["outcome"] = OUTCOME_ABORTED
        return record

    if error_message:
        record["outcome"] = OUTCOME_ERROR
        record["error"] = error_message
        return record

    parsed, parse_error = _parse_spectrum(spectrum)
    if parse_error:
        record["outcome"] = OUTCOME_ERROR
        record["error"] = parse_error
        return record

    if not _has_usable_limits(limits) or not _has_reference_curve(reference):
        record["outcome"] = OUTCOME_REFERENCE_MISSING
        return record

    deviations, compare_error = _compare_to_reference(parsed, reference, limits)
    record["deviations"] = deviations
    if compare_error:
        record["outcome"] = OUTCOME_ERROR
        record["error"] = compare_error
        return record

    if any(item["fail"] for item in deviations):
        record["outcome"] = OUTCOME_FAIL
    else:
        record["outcome"] = OUTCOME_PASS
    return record


def save_evidence(result, output_dir):
    """Schreibt das Nachweisschema eines Laufs als JSON."""
    os.makedirs(output_dir, exist_ok=True)
    channel = result.get("channel")
    channel_part = "k%s" % channel if channel is not None else "k-"
    stamp = result.get("timestamp", "ohne-zeit").replace(":", "")
    filename = "referenz_%s_%s.json" % (channel_part, stamp)
    path = os.path.join(output_dir, filename)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(result, handle, indent=2, ensure_ascii=False)
        handle.write("\n")
    return path


def lcd_status_lines(result):
    """Vier deutsche LCD-Zeilen mit je höchstens 20 Zeichen."""
    outcome = result.get("outcome", OUTCOME_ERROR)
    line1 = _LCD_TEXT.get(outcome, _LCD_TEXT[OUTCOME_ERROR])[:20]
    channel = result.get("channel")
    line2 = ("Kanal %s" % channel)[:20] if channel is not None else ""
    dummy = result.get("dummy_cell_id") or ""
    line3 = ("Dummy %s" % dummy)[:20] if dummy else ""
    line4 = "SELECT=weiter"[:20]
    return (line1, line2, line3, line4)


def _parse_spectrum(spectrum):
    if not isinstance(spectrum, dict):
        return None, "Spektrum fehlt oder ist unvollstaendig"
    freqs = spectrum.get("frequencies_hz")
    real = spectrum.get("z_real_ohm")
    imag = spectrum.get("z_imag_ohm")
    if not freqs or not real or not imag:
        return None, "Spektrum fehlt oder ist unvollstaendig"
    if not (len(freqs) == len(real) == len(imag)):
        return None, "Spektrum fehlt oder ist unvollstaendig"
    mag = []
    phase = []
    for re_val, im_val in zip(real, imag):
        if re_val is None or im_val is None:
            return None, "Spektrum fehlt oder ist unvollstaendig"
        mag.append(math.hypot(re_val, im_val))
        phase.append(math.degrees(math.atan2(im_val, re_val)))
    return {
        "frequencies_hz": list(freqs),
        "z_mag_ohm": mag,
        "phase_deg": phase,
    }, None


def _has_usable_limits(limits):
    if not isinstance(limits, dict):
        return False
    return limits.get("mag_rel") is not None and limits.get("phase_deg") is not None


def _has_reference_curve(reference):
    if not isinstance(reference, dict):
        return False
    freqs = reference.get("frequencies_hz")
    mag = reference.get("z_mag_ohm")
    phase = reference.get("phase_deg")
    return bool(freqs) and bool(mag) and bool(phase) and len(freqs) == len(mag) == len(phase)


def _compare_to_reference(measured, reference, limits):
    ref_f = reference["frequencies_hz"]
    meas_f = measured["frequencies_hz"]
    if min(meas_f) > min(ref_f) or max(meas_f) < max(ref_f):
        return [], "Messbereich deckt die Referenzfrequenzen nicht ab"

    mag_lim = float(limits["mag_rel"])
    phase_lim = float(limits["phase_deg"])
    deviations = []
    for freq, ref_mag, ref_phase in zip(
        ref_f, reference["z_mag_ohm"], reference["phase_deg"]
    ):
        meas_mag = _interp(meas_f, measured["z_mag_ohm"], freq)
        meas_phase = _interp(meas_f, measured["phase_deg"], freq)
        mag_rel = abs(meas_mag - ref_mag) / ref_mag if ref_mag else abs(meas_mag)
        phase_err = abs(meas_phase - ref_phase)
        fail = mag_rel > mag_lim or phase_err > phase_lim
        deviations.append({
            "frequency_hz": freq,
            "mag_rel": mag_rel,
            "phase_deg": phase_err,
            "fail": fail,
        })
    return deviations, None


def _interp(xs, ys, x):
    if x <= xs[0]:
        return ys[0]
    if x >= xs[-1]:
        return ys[-1]
    for i in range(1, len(xs)):
        if x <= xs[i]:
            span = xs[i] - xs[i - 1]
            if span == 0:
                return ys[i]
            t = (x - xs[i - 1]) / span
            return ys[i - 1] + t * (ys[i] - ys[i - 1])
    return ys[-1]


def main(argv=None):
    import argparse

    parser = argparse.ArgumentParser(
        description="Offline-Bewertung einer Dummyzellen-Spektrumdatei."
    )
    parser.add_argument("--spectrum", required=True, help="JSON-Spektrumdatei")
    parser.add_argument("--out", required=True, help="Ordner fuer den Nachweis")
    parser.add_argument("--config", help="wartung_config.json")
    parser.add_argument("--channel", type=int)
    parser.add_argument("--reference", help="JSON-Referenz mit optionalen limits")
    parser.add_argument("--aborted", action="store_true")
    args = parser.parse_args(argv)

    dummy_cell_id = None
    settings = None
    reference_path = args.reference
    if args.config:
        config = load_run_config(args.config)
        dummy_cell_id = config["dummy_cell_id"]
        settings = config["settings"]
        if not reference_path:
            reference_path = config["reference_path"]
    path = evaluate_from_files(
        spectrum_path=args.spectrum,
        output_dir=args.out,
        channel=args.channel,
        dummy_cell_id=dummy_cell_id,
        settings=settings,
        reference_path=reference_path,
        aborted=args.aborted,
    )
    print(path)


if __name__ == "__main__":
    main()
