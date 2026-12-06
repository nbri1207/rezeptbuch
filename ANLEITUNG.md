# Rezeptbuch – Installation

Die App ist eine Web-App (PWA). Damit sie sich auf Android und iPad installieren lässt
und offline läuft, muss der Ordner einmal über **HTTPS** erreichbar sein.
Die Rezepte selbst landen **nicht** auf dem Server, sondern bleiben auf dem jeweiligen Gerät.

## 1. Hosten (einmalig) – am einfachsten mit GitHub Pages

1. Auf github.com ein neues Repository anlegen, z. B. `rezeptbuch` (öffentlich).
2. „Add file → Upload files“ → den **Inhalt** dieses Ordners hochladen
   (`index.html`, `manifest.webmanifest`, `sw.js`, Ordner `icons`).
3. Settings → Pages → Source: „Deploy from a branch“, Branch `main`, Ordner `/ (root)` → Save.
4. Nach ca. 1 Minute ist die App erreichbar unter
   `https://<dein-github-name>.github.io/rezeptbuch/`

Alternativ geht jeder andere Webserver mit HTTPS (z. B. ein eigener Server mit Zertifikat).

## 2. Auf dem Gerät installieren

**Android (Chrome):** Adresse öffnen → Menü ⋮ → „App installieren“.

**iPad (Safari):** Adresse öffnen → Teilen-Symbol → „Zum Home-Bildschirm“.
Wichtig: Auf dem iPad immer über das Symbol auf dem Home-Bildschirm öffnen –
dort sind die Daten dauerhaft gespeichert.

## 3. Daten sichern / übertragen

„Mehr“ → „Backup speichern“ erzeugt eine `.json`-Datei mit allen Rezepten, Fotos und Wochenplänen.
Auf einem anderen Gerät: „Mehr“ → „Backup laden“ → „Zusammenführen“ oder „Alles ersetzen“.

## 4. Updates einspielen

Geänderte Dateien hochladen und in `sw.js` die Zeile `const CACHE = 'rezeptbuch-v1'`
hochzählen (v2, v3, …). Die App lädt das Update beim nächsten Öffnen mit Internet;
ggf. App einmal schließen und neu öffnen. Die gespeicherten Rezepte bleiben erhalten.

## Optional: echte APK-Datei für Android

Aus der gehosteten Adresse lässt sich mit https://www.pwabuilder.com eine APK erzeugen
(Adresse eingeben → „Package for stores“ → Android). Für den Alltag reicht aber die
Installation über Chrome – sie verhält sich wie eine normale App.

## 5. Rezepte mit Freundinnen teilen (Supabase)

1. Auf supabase.com ein kostenloses Projekt anlegen (Region Frankfurt).
2. Im SQL Editor den Inhalt von `supabase-setup.sql` ausführen.
3. Unter Authentication einen Benutzer für die Besitzerin anlegen („Auto Confirm User“)
   und „Allow new users to sign up“ ausschalten.
4. Project URL und anon/publishable Key in `config.js` eintragen
   (niemals den service_role/secret Key!).
5. In der App: „Mehr“ → anmelden → „Freigabe-Link erstellen“ → Link an Freundinnen schicken.
   Freundinnen brauchen kein Konto. Rezepte mit Haken „Privat“ werden nicht geteilt.

Hinweis: Kostenlose Supabase-Projekte werden nach einer Woche ohne Aktivität pausiert
(vorher kommt eine Warn-Mail). Die App funktioniert dann lokal weiter; im Supabase-Dashboard
lässt sich das Projekt wieder starten.
