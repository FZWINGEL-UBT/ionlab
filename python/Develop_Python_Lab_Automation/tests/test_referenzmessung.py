# -*- coding: utf-8 -*-
"""Offline-Prüfungen der Referenzmessung ohne GPIO, LCD und Thales."""

import json
import math
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
APP_ROOT = os.path.dirname(HERE)
if APP_ROOT not in sys.path:
    sys.path.insert(0, APP_ROOT)

from actions.referenzmessung import (
    OUTCOME_ABORTED,
    OUTCOME_ERROR,
    OUTCOME_FAIL,
    OUTCOME_PASS,
    OUTCOME_REFERENCE_MISSING,
    evaluate_from_files,
    evaluate_run,
    lcd_status_lines,
    load_reference,
    load_run_config,
    save_evidence,
)


def _spectrum(frequencies, mag, phase_deg):
    real = []
    imag = []
    for m, p in zip(mag, phase_deg):
        rad = math.radians(p)
        real.append(m * math.cos(rad))
        imag.append(m * math.sin(rad))
    return {
        "frequencies_hz": list(frequencies),
        "z_real_ohm": real,
        "z_imag_ohm": imag,
    }


FREQS = [1.0, 10.0, 100.0]
MAG = [10.0, 8.0, 5.0]
PHASE = [-5.0, -20.0, -45.0]


class EvaluateRunTests(unittest.TestCase):
    def test_complete_spectrum_without_reference_is_reference_missing(self):
        result = evaluate_run(
            spectrum=_spectrum(FREQS, MAG, PHASE),
            channel=1,
            dummy_cell_id="dummy-a",
            settings={"Ampl": 0.01},
        )
        self.assertEqual(result["outcome"], OUTCOME_REFERENCE_MISSING)
        self.assertEqual(result["channel"], 1)
        self.assertEqual(result["dummy_cell_id"], "dummy-a")
        self.assertEqual(len(result["spectrum"]["frequencies_hz"]), 3)

    def test_missing_spectrum_is_error(self):
        result = evaluate_run(spectrum=None, channel=1)
        self.assertEqual(result["outcome"], OUTCOME_ERROR)

    def test_incomplete_spectrum_is_error(self):
        result = evaluate_run(
            spectrum={
                "frequencies_hz": [1.0, 10.0],
                "z_real_ohm": [1.0],
                "z_imag_ohm": [0.0, 0.0],
            },
            channel=2,
        )
        self.assertEqual(result["outcome"], OUTCOME_ERROR)

    def test_operator_abort_is_aborted(self):
        result = evaluate_run(
            spectrum=_spectrum(FREQS, MAG, PHASE),
            channel=1,
            aborted=True,
        )
        self.assertEqual(result["outcome"], OUTCOME_ABORTED)

    def test_reference_without_limits_is_reference_missing(self):
        reference = {
            "dummy_cell_id": "dummy-a",
            "frequencies_hz": FREQS,
            "z_mag_ohm": MAG,
            "phase_deg": PHASE,
        }
        result = evaluate_run(
            spectrum=_spectrum(FREQS, MAG, PHASE),
            channel=1,
            reference=reference,
        )
        self.assertEqual(result["outcome"], OUTCOME_REFERENCE_MISSING)

    def test_within_limits_is_pass(self):
        reference = {
            "dummy_cell_id": "dummy-a",
            "frequencies_hz": FREQS,
            "z_mag_ohm": MAG,
            "phase_deg": PHASE,
            "limits": {"mag_rel": 0.05, "phase_deg": 2.0},
        }
        result = evaluate_run(
            spectrum=_spectrum(FREQS, MAG, PHASE),
            channel=3,
            dummy_cell_id="dummy-a",
            reference=reference,
        )
        self.assertEqual(result["outcome"], OUTCOME_PASS)
        self.assertTrue(result["deviations"])

    def test_outside_limits_is_fail(self):
        reference = {
            "dummy_cell_id": "dummy-a",
            "frequencies_hz": FREQS,
            "z_mag_ohm": MAG,
            "phase_deg": PHASE,
            "limits": {"mag_rel": 0.01, "phase_deg": 0.5},
        }
        measured = _spectrum(FREQS, [10.5, 8.0, 5.0], PHASE)
        result = evaluate_run(
            spectrum=measured,
            channel=1,
            dummy_cell_id="dummy-a",
            reference=reference,
        )
        self.assertEqual(result["outcome"], OUTCOME_FAIL)

    def test_previous_spectrum_without_limits_does_not_pass(self):
        previous = _spectrum(FREQS, MAG, PHASE)
        result = evaluate_run(
            spectrum=_spectrum(FREQS, MAG, PHASE),
            channel=1,
            previous_spectrum=previous,
        )
        self.assertEqual(result["outcome"], OUTCOME_REFERENCE_MISSING)
        self.assertNotEqual(result["outcome"], OUTCOME_PASS)


class EvidenceAndDisplayTests(unittest.TestCase):
    def test_save_evidence_keeps_spectrum_with_run_metadata(self):
        result = evaluate_run(
            spectrum=_spectrum(FREQS, MAG, PHASE),
            channel=4,
            dummy_cell_id="dummy-a",
            settings={"Ampl": 0.01, "lowfreq": 0.1},
        )
        with tempfile.TemporaryDirectory() as tmp:
            path = save_evidence(result, tmp)
            self.assertTrue(os.path.isfile(path))
            with open(path, "r", encoding="utf-8") as handle:
                saved = json.load(handle)
        self.assertEqual(saved["outcome"], OUTCOME_REFERENCE_MISSING)
        self.assertEqual(saved["channel"], 4)
        self.assertEqual(saved["dummy_cell_id"], "dummy-a")
        self.assertEqual(saved["settings"]["Ampl"], 0.01)
        self.assertEqual(saved["spectrum"]["frequencies_hz"], FREQS)
        self.assertIn("timestamp", saved)
        self.assertIn("reference", saved)
        self.assertIn("limits", saved)
        self.assertIn("deviations", saved)

    def test_lcd_lines_fit_display_and_use_german_status(self):
        result = evaluate_run(spectrum=_spectrum(FREQS, MAG, PHASE), channel=1)
        lines = lcd_status_lines(result)
        self.assertEqual(len(lines), 4)
        for line in lines:
            self.assertLessEqual(len(line), 20)
        self.assertIn("Referenz fehlt", lines[0])

    def test_load_reference_returns_none_for_missing_file(self):
        self.assertIsNone(load_reference("nicht_vorhanden.json"))

    def test_load_run_config_reads_optional_reference_fields(self):
        config = load_run_config(os.path.join(APP_ROOT, "wartung_config.json"))
        self.assertIsNone(config["dummy_cell_id"])
        self.assertIsNone(config["reference_path"])
        self.assertEqual(config["evidence_dir"], "referenz_ergebnisse")
        self.assertEqual(config["settings"]["Ampl"], 1.0)
        self.assertEqual(config["settings"]["Mode"], "Pad4ModeVOLTAGE")

    def test_evaluate_from_files_writes_reference_missing_evidence(self):
        spectrum = _spectrum(FREQS, MAG, PHASE)
        with tempfile.TemporaryDirectory() as tmp:
            spec_path = os.path.join(tmp, "spektrum.json")
            out_dir = os.path.join(tmp, "out")
            with open(spec_path, "w", encoding="utf-8") as handle:
                json.dump(spectrum, handle)
            path = evaluate_from_files(
                spectrum_path=spec_path,
                output_dir=out_dir,
                channel=2,
                dummy_cell_id="dummy-a",
            )
            with open(path, "r", encoding="utf-8") as handle:
                saved = json.load(handle)
        self.assertEqual(saved["outcome"], OUTCOME_REFERENCE_MISSING)
        self.assertEqual(saved["channel"], 2)


if __name__ == "__main__":
    unittest.main()
