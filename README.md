# MassiveLyrics

Songtexte als lebendiges Wallpaper für den Mac: Jedes Wort erscheint, wenn es gesungen wird, vor Szenen, die auf die Musik reagieren. Kostenlos.

*Animated, word-by-word lyrics and music-reactive scenes on your Mac desktop. Free. The interface is in German.*

![Szenen](Bilder/szenen.jpg)
![Storyboard](Bilder/storyboard.jpg)

## Laden

**[MassiveLyrics.zip herunterladen](https://github.com/manuel-the-dev/massivelyrics/releases/latest/download/MassiveLyrics.zip)**

Braucht einen Mac mit Apple-Chip und macOS 26 oder neuer.

1. Zip öffnen und MassiveLyrics in den Ordner «Programme» ziehen.
2. MassiveLyrics öffnen. macOS blockiert die App beim ersten Mal, weil sie nicht bei Apple beglaubigt ist.
3. Systemeinstellungen → Datenschutz & Sicherheit → ganz unten bei MassiveLyrics «Dennoch öffnen».
4. Zugriff auf Apple Music oder Spotify und auf den Ton des Macs erlauben, dann einen Song abspielen.
5. Für genaues Timing: Einstellungen → Allgemein → «Hörmodell laden» (rund 550 MB, einmalig).

⌘L öffnet das Menü, solange die App läuft.

## Was drin ist

- 32 Textvorlagen, darunter ein Storyboard, das den Song als Comic erzählt
- 80 Szenen, davon 8 Räume in 3D und 3 aus dem Album-Cover
- Freie Textfarbe, Symbole für über 3300 Wörter, eigene Textdateien (LRC, SRT, TTML …)
- Lernt das Timing beim Hören und wird mit jedem Abspielen genauer

## Datenschutz

Titel, Künstler und Länge des laufenden Songs gehen an LRCLIB und NetEase, um den Text zu finden. Der Ton bleibt auf dem Mac und wird nicht gespeichert. Es gibt kein Konto und keine Statistik.

## Selbst bauen

`bash Scripts/build.sh` (Xcode 26 oder neuer), Tests mit `swift test`.

## Fremde Teile

- Auto in drei Szenen: gerenderte Bilder von «Porsche 911 (930) Turbo 1975» von Lexyc16, Sketchfab, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- Hörmodell: MMS Forced Aligner (MMS_FA) von Meta, für Core ML umgewandelt, [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), nur für nicht kommerzielle Zwecke
- Songtexte gehören ihren Rechteinhabern und sind nicht Teil dieses Projekts

Ein Hobbyprojekt ohne Verbindung zu Apple, Spotify oder anderen Lyrics-Apps.
