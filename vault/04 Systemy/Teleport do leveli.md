---
tags: [system]
---
# Teleport do leveli

Teleport jest tylko w [[Panel admina|panelu admina]], w zakładce Teleport. Skrypt: `ServerScriptService.TeleportSerwer` (kopia: `skrypty/teleport/`). Zna miejsca leveli i przenosi gracza, gdy poprosi o to panel przez `ServerStorage.PanelTeleport`.

Kto siedzi na kupie w jelitach, najpierw z niej schodzi (`ServerStorage.ZejdzZKupy`, robi ją `JelitaSerwer`), bo jest do niej przyczepiony.

Model postaci gracza nie ma `PrimaryPart`, więc `PivotTo` doliczało drogę przebytą od ostatniego przeniesienia i gracz lądował pod podłogą. `TeleportSerwer` ustawia `PrimaryPart` przy każdym odrodzeniu, co naprawia też przeniesienia w skryptach leveli. Po teleporcie z kupy przez chwilę pilnuje, czy gra nie cofnęła gracza.

## Nowy level
Dopisać go w `LEVELE`, `ORGANY`, `gdzie` i (gdy ma fazy) `FAZY` w `TeleportSerwer` oraz w `LEVELS` w `AdminPanelClient`.

## Usunięte 23.12.2026
Z ekranu twórcy gry zniknęły osobne przyciski **FLY** (na środku u góry) i **TELEPORT TO LEVELS** (po prawej), a z nimi **SKIP ROOM / PHASE** i **SKIP THIS LEVEL**. Latanie, teleport i pomijanie (SKIP PHASE, SKIP ORGAN w zakładce Main) są w panelu admina.

Funkcje pomijania w skryptach leveli (`PominPokoj`, `PominFaze`, `PominBrzuch`, `PominOczy`, `PominJelita`, `PominRece`, `PominKamien`) zostały i używa ich SKIP PHASE. Stare skrypty są w historii repo: `FlyKlient`, `TeleportKlient` i `TeleportSerwer` w commicie `72e7dae`, folder `skrypty/teleport/`.
