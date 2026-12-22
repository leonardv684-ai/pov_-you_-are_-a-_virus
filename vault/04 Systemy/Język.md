---
tags: [system]
---
# Język

Duży ruchomy język w [[01 Usta|ustach]], model `Workspace.język`.

- Siatka z 8 kośćmi: Nasada, Seg1-Seg6, Czubek. Podnosi się falą od nasady do czubka.
- Pełny ruch trwa **2,4 s**.
- Podniesiony dotyka podniebienia, a nad dziurą do gardła zostaje około 7 studów.
- Gracz steruje promptem „Raise tongue” / „Close tongue” (klawisz E albo kliknięcie w prompt), widocznym **tylko z wykałaczką w ręce** ([[Narzędzia]]).
- Leżący język zasłania dziurę do [[03 Płuca|płuc]], podniesiony ją odsłania.
- Kolizje jadą razem z kośćmi, więc po języku można chodzić.
- Kolizje mają kształt siatki: 8 wypukłych brył, po jednej na kość. Wcześniej były to węższe bloki i wirus wchodził w boki języka. Bryły buduje `skrypty/usta/KolizjeJezyka.lua` (uruchamiany ręcznie w Studio, trzeba powtórzyć po zmianie siatki języka). Naprawione 22.12.2026, przetestowane przez użytkownika.

Z dowolnego skryptu serwera:

```lua
ServerStorage.PodnoszenieJezyka:Fire(true)   -- podnieś
ServerStorage.PodnoszenieJezyka:Fire(false)  -- opuść
ServerStorage.PodnoszenieJezyka:Fire()       -- przełącz
```
