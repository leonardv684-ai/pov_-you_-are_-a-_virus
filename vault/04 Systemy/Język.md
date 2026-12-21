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

Z dowolnego skryptu serwera:

```lua
ServerStorage.PodnoszenieJezyka:Fire(true)   -- podnieś
ServerStorage.PodnoszenieJezyka:Fire(false)  -- opuść
ServerStorage.PodnoszenieJezyka:Fire()       -- przełącz
```
