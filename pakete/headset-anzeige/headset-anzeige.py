"""Headset-Anzeige: Symbol unten rechts mit Akku und Einstellungen.

Nutzt das Programm headsetcontrol (Astro A50 Gen 4/5 und viele andere).
"""
import json
import os
import subprocess
import sys

from PyQt6.QtCore import Qt, QTimer
from PyQt6.QtGui import QAction, QActionGroup, QColor, QFont, QIcon, QPainter, QPixmap
from PyQt6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

HC = os.environ.get("HEADSETCONTROL", "headsetcontrol")
TEST = ["--test-device"] if os.environ.get("HEADSET_TEST") else []


def hc(*args):
    try:
        out = subprocess.run([HC, *TEST, *args, "-o", "json"], capture_output=True, text=True, timeout=15).stdout
        geraete = json.loads(out).get("devices", [])
        return geraete[0] if geraete else None
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return None


def symbol(text, farbe):
    bild = QPixmap(64, 64)
    bild.fill(Qt.GlobalColor.transparent)
    p = QPainter(bild)
    p.setRenderHint(QPainter.RenderHint.Antialiasing)
    p.setBrush(QColor(farbe))
    p.setPen(Qt.PenStyle.NoPen)
    p.drawRoundedRect(2, 2, 60, 60, 14, 14)
    p.setPen(QColor("white"))
    f = QFont()
    f.setBold(True)
    f.setPixelSize(30 if len(text) <= 2 else 24)
    p.setFont(f)
    p.drawText(bild.rect(), Qt.AlignmentFlag.AlignCenter, text)
    p.end()
    return QIcon(bild)


class Anzeige:
    def __init__(self, app):
        self.app = app
        self.tray = QSystemTrayIcon(symbol("?", "#666666"))
        self.menue = QMenu()
        self.tray.setContextMenu(self.menue)
        self.tray.activated.connect(lambda _grund: self.aktualisieren())
        self.tray.show()
        self.timer = QTimer()
        self.timer.timeout.connect(self.aktualisieren)
        self.timer.start(60_000)
        self.aktualisieren()

    def setzen(self, *args):
        hc(*args)
        self.aktualisieren()

    def auswahl(self, titel, optionen, schalter):
        unter = self.menue.addMenu(titel)
        gruppe = QActionGroup(unter)
        for name, wert in optionen:
            a = QAction(name, unter)
            gruppe.addAction(a)
            a.triggered.connect(lambda _c=False, w=wert: self.setzen(schalter, str(w)))
            unter.addAction(a)

    def aktualisieren(self):
        d = hc("-b", "-m")
        self.menue.clear()
        if not d or d.get("status") != "success":
            self.tray.setIcon(symbol("–", "#666666"))
            self.tray.setToolTip("Headset nicht gefunden (Basisstation per USB angesteckt?)")
            self.menue.addAction("Headset nicht gefunden").setEnabled(False)
        else:
            caps = set(d.get("capabilities_str", []))
            akku = d.get("battery", {})
            stufe = akku.get("level", -1)
            if akku.get("status") == "BATTERY_CHARGING":
                text, farbe, info = "⚡", "#2e7d32", "lädt"
            elif stufe >= 0:
                farbe = "#c62828" if stufe <= 15 else "#ef6c00" if stufe <= 30 else "#2e7d32"
                text, info = str(stufe), f"{stufe} %"
            else:
                text, farbe, info = "?", "#666666", "Headset aus"
            self.tray.setIcon(symbol(text, farbe))
            name = d.get("device", "Headset")
            zeilen = [name, f"Akku: {info}"]
            if "chatmix" in d:
                zeilen.append(f"Chatmix: {d['chatmix']} (64 = Mitte)")
            self.tray.setToolTip("\n".join(zeilen))
            for z in zeilen:
                self.menue.addAction(z).setEnabled(False)
            self.menue.addSeparator()
            if "sidetone" in caps:
                self.auswahl("Mithören (eigene Stimme)", [("Aus", 0), ("Leise", 32), ("Mittel", 64), ("Laut", 128)], "-s")
            if "equalizer preset" in caps:
                n = d.get("equalizer_presets_count", 4)
                namen = list(d.get("equalizer_presets", {}))
                self.auswahl("Klang (Equalizer)", [(namen[i] if i < len(namen) else f"Voreinstellung {i + 1}", i) for i in range(n)], "-p")
            if "lights" in caps:
                self.auswahl("Lichter", [("An", 1), ("Aus", 0)], "-l")
            if "voice prompts" in caps:
                self.auswahl("Sprachansagen", [("An", 1), ("Aus", 0)], "-v")
            if "inactive time" in caps:
                self.auswahl("Automatisch aus nach", [("Nie", 0), ("15 Minuten", 15), ("30 Minuten", 30), ("60 Minuten", 60)], "-i")
        self.menue.addSeparator()
        self.menue.addAction("Neu einlesen").triggered.connect(self.aktualisieren)
        self.menue.addAction("Beenden").triggered.connect(self.app.quit)


def main():
    app = QApplication(sys.argv)
    app.setQuitOnLastWindowClosed(False)
    app.setDesktopFileName("headset-anzeige")
    app.anzeige = Anzeige(app)  # Verweis halten, sonst räumt Python auf
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
