---
tags: [gra, lobby]
---
# Lobby i windy

Miejsce „pov:Jesteś wirusem”. Styl: neonowe wnętrze organizmu, z żyłkami, śluzem i krwią w oknach.

![[lobby.jpg]]

## Windy (`Workspace.Elevators.Handler`)
- Solo, Duo, Trio, Quad: 1, 2, 3 lub 4 graczy.
- Odliczanie 15 s. Pełna winda: najwyżej 5 s i czas leci 3 razy szybciej.
- Teleport całej grupy na prywatny serwer miejsca „ludzkie ciało”.
- Prywatny serwer tworzy `TeleportOptions.ReservedServerId` z nowym GUID. Stare `ShouldReserveServer` Roblox już nie wspiera (zmienione 22.12.2026, działa w grze).
- Winda wysyła jedną prośbę o teleport i trzyma graczy w środku, z ciemnym ekranem, aż Roblox uruchomi serwer (zwykle kilkanaście sekund). W tym czasie nikt inny do niej nie wejdzie.
- Przed wejście odstawia tylko wtedy, gdy Roblox zgłosi błąd albo po 60 s (`TELEPORT_TIMEOUT`). Czeka na publikację lobby i test.

## Wystrój
- Ściany, podłoga i sufit „żyją”: żyłki pulsują, serce bije, krew płynie.
- **Lag przy obracaniu kamerą (23.12.2026):** żyłki (ok. 3000 części) pulsują kolorem, a nie przezroczystością. Zmiana przezroczystości tylu części naraz podnosiła klatkę z 17 do 35–44 ms. Skrypty: `WallDecor.Alive`, `FloorDecor.Alive`, `CeilingDecor.Alive`, `Elevators.WallPulse`. Zasada: nie zmieniać w pętli `Transparency` setek części. Czeka na publikację lobby i test.
- Wirusy na budkach (`BoothViruses.Spin`) obracają się w dwóch grupach na zmianę, żeby klatka miała o połowę mniej pracy (23.12.2026). Czeka na publikację lobby i test.
- Budki sprzedawców: „I sell TEETH for Robux” i „I sell CLASSES for teeth”. Zobacz [[Zęby i sklep]].
- Na środku lobby nie ma już drugiej kopii białego handlarza (usunięta 22.12.2026). Został ten w budce z zębami.

## Panel admina
Od 23.12.2026 lobby też go ma: [[Panel admina]].

## Do posprzątania
- `LobbyMatchmaking` to stara kolejka z przykładowym Place ID 1818, nadal włączona.
- `ElevatorHandler_Old` i `RobuxShop_Old` leżą w ServerStorage.
