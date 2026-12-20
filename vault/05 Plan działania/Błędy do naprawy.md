---
tags: [plan, błędy]
---
# Błędy do naprawy

Znalezione podczas czytania skryptów 20.12.2026. Nic z tej listy nie zostało jeszcze zmienione ani sprawdzone w teście gry.

## Pilne
- [ ] **Zęby mogą przepaść.** `zapisywanie` nie obsługuje błędów DataStore. Gdy odczyt się nie uda, gracz ma 0 i to 0 zapisze się przy wyjściu. Dotyczy też zębów kupionych za Robux, w obu miejscach.
- [ ] **Deski znikają tylko u jednego gracza.** Skrypt `Hammer.destroy` działa po stronie gracza, więc reszta drużyny nadal widzi deskę.
- [ ] **Wirus działa podwójnie.** `VirusController` uruchamia każdego wirusa dwa razy: podwójne obrażenia i szybszy ruch.

## Średnie
- [ ] `krwinka.Script` zaczyna się od zbędnej litery `w` i się nie uruchamia, więc krwinki nie znikają po 45 s.
- [ ] `Spawner` tworzy krwinkę w każdej klatce. Lepiej kilka na sekundę.
- [ ] Młotek liczy uderzenia łącznie: po pierwszej rozbitej desce każda następna pęka od jednego ciosu.
- [ ] Skrypt w `SwordToCollect` szuka `Weld`, którego miecz nie ma. Miecz działa dzięki `SwordService`, ale w konsoli jest błąd.
- [ ] `player collision` działa tylko przy wejściu. Po śmierci gracz traci grupę kolizji.

## Drobne
- [ ] Powtórzone te same pętle: skrypt postaci (3 razy), `ANNIMACJA` zęba (2 razy).
- [ ] Włączone stare `LobbyMatchmaking` w lobby.
- [ ] `Config.StudioIsOwner = true` w panelu admina: każdy testujący w Studio ma pełne prawa.
