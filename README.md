# Pelican Ride

Ein Pelikan radelt bei Sonnenuntergang über eine kurvige Landstraße. Die Godot-Version basiert auf der MIT-lizenzierten Pelican-Ride-Vorlage von ChetasLua.

## Starten

Im Projektordner mit Godot 4 starten.

```sh
~/.local/bin/Godot --path .
```

Zum Bearbeiten `project.godot` im Godot-Editor öffnen.

| Eingabe | Aktion |
| --- | --- |
| Maus ziehen | Kamera um den Pelikan drehen |
| Mausrad oder ↑ / ↓ | Trittfrequenz von 12 bis 120 U/min ändern |
| Umschalt + Mausrad | Zoomen |
| Leertaste | Hüpfen |
| W | Winken |
| S oder Klick auf den Pelikan | Krächzen |
| B oder Klick auf den Lenker | Klingeln |
| F oder Klick auf Korb oder Himmel | Fisch werfen |
| R | Startanimation wiederholen |

Die Kamera wechselt automatisch ihre Perspektive und kehrt nach dem Ziehen dorthin zurück. Die 3D-Szene wird intern mit 384 × 256 Pixeln gerendert. Shader setzen die Low-Poly-Geometrie mit abgestuftem Licht, einer 15-Bit-Farbpalette und 4 × 4-Dithering in Szene. Meshes, Landschaft und Soundeffekte entstehen im Projektcode.
