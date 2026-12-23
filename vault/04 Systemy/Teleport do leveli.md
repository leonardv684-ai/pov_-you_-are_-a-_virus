---
tags: [system]
---
# Teleport do leveli

Teleport jest tylko w [[Panel admina|panelu admina]], w zakładce Teleport. Skrypt: `ServerScriptService.TeleportSerwer` (kopia: `skrypty/teleport/`). Zna miejsca leveli i przenosi gracza, gdy poprosi o to panel przez `ServerStorage.PanelTeleport`.

## Nowy level
Dopisać go w `LEVELE` w `TeleportSerwer` i w `LEVELS` w `AdminPanelClient`.

## Usunięte 23.12.2026
Z ekranu twórcy gry zniknęły osobne przyciski **FLY** (na środku u góry) i **TELEPORT TO LEVELS** (po prawej), a z nimi **SKIP ROOM / PHASE** i **SKIP THIS LEVEL**. Latanie i teleport są w panelu admina, pomijania leveli tam nie ma.

Funkcje pomijania w skryptach leveli (`PominPokoj`, `PominFaze`, `PominBrzuch`, `PominOczy`, `PominKamien`) zostały, ale nic ich teraz nie używa. Stare skrypty są w historii repo: `FlyKlient`, `TeleportKlient` i `TeleportSerwer` w commicie `72e7dae`, folder `skrypty/teleport/`.
