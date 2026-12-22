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
- Prywatny serwer tworzy `TeleportOptions.ReservedServerId` z nowym GUID. Stare `ShouldReserveServer` Roblox już nie wspiera (zmienione 22.12.2026, czeka na publikację lobby i test).
- Gdy teleport się nie uda, winda odstawia graczy z powrotem przed wejście.

## Wystrój
- Ściany, podłoga i sufit „żyją”: żyłki pulsują, serce bije, krew płynie.
- Budki sprzedawców: „I sell TEETH for Robux” i „I sell CLASSES for teeth”. Zobacz [[Zęby i sklep]].

## Do posprzątania
- `LobbyMatchmaking` to stara kolejka z przykładowym Place ID 1818, nadal włączona.
- `ElevatorHandler_Old` i `RobuxShop_Old` leżą w ServerStorage.
