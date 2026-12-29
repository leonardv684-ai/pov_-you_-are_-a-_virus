---
tags: [plan, błędy]
---
# Błędy do naprawy

## Do sprawdzenia przez Was
- [ ] Kupno zębów w opublikowanej grze po zmianie zapisu
- [ ] Podniesienie miecza promptem
- [ ] [[Kamień nazębny]] w 2 osoby: czy znika u obu
- [ ] Trudność wirusa lvl 2, bo bije teraz o połowę słabiej

- [ ] Ślizganie: czy wirus stoi w miejscu na zboczach w naczyniu i w nosie ([[Postać wirusa]])
- [ ] Czy da się jeszcze ominąć naczynie górą ([[04 Krwiobieg]])

## Otwarte
- [ ] **Cienka albo pusta kolizja w innych organach**, ten sam błąd co w brzuchu (sprawdzone 29.12.2026 w Studio, bez Play). Część sprawdzonych miejsc, w których za cienką kolizją zmieści się wirus: krwiobieg 23% (`Sciany naczynia`: strop i dno), nos 17% (`Podloga w nosie`, `nozdrze`, komory wejść), usta 14% (`glowna podloga`, `Floor`, `InnerBody`), jelita 10% (ściany wszystkich pokoi), płuca 5–6% (ściany płuc i tuneli). Przełyk prawie 0%. Oczy niezmierzone do końca. Lobby bez tego błędu.
- [ ] Darmowy model `Rainbow Star Periastron` w Workspace sypie błędami przy starcie gry. Do usunięcia, jeśli go nie używacie.
- [ ] `Config.StudioIsOwner = true` w panelu admina: każdy testujący w Studio ma pełne prawa. Zostawione celowo, dotyczy tylko Studio.

## Naprawione 29.12.2026
- [x] **Utykanie w ścianach brzucha** (zgłoszone w Great Hall, bez noclipa). Wycięte bryły miały w fizyce tylko cienką skorupę i puste wnętrze, więc przy małej liczbie klatek wirus mógł ją przeskoczyć. Nad przejściami z Great Hall do jeziora i do labiryntu były też dziury w kolizji. Teraz za skorupą stoją lite, niewidzialne klocki: `Brzuch.wypelnienie`, skrypt `WypelnienieScian`. Czeka na test w grze.

## Naprawione 20.12.2026
- [x] **Zapis zębów.** Nowy moduł `ServerStorage.TeethData` w obu miejscach. Zapisuje różnicę zamiast całej liczby, ponawia próby, zapisuje co 90 s i przy zamykaniu serwera.
- [x] **Zakup za Robux** jest zatwierdzany dopiero po udanym zapisie zębów.
- [x] **Deski** rozbija serwer (`DeskaService`), więc znikają u wszystkich. Każda ma własne 3 uderzenia.
- [x] **Wirus** ma jedną pętlę zamiast dwóch.
- [x] `krwinka` znika po 45 s, a spawner tworzy około 8 krwinek na sekundę.
- [x] Miecz: usunięte szukanie `Weld`, którego nie było.
- [x] Grupa kolizji `players` działa też po odrodzeniu.
- [x] Usunięte powtórzone pętle w skrypcie postaci i w animacji zęba.
- [x] Wyłączony `LobbyMatchmaking` w lobby. I tak nigdy nikogo nie teleportował.

## Uwaga na wtyczkę do bloków
Część poprawionych skryptów powstała z bloków: `zapisywanie`, `Products`, `Spawner`, `player collision`, `ANNIMACJA`, skrypt postaci. **Zapisanie ich ponownie z edytora bloków może przywrócić starą wersję.**
