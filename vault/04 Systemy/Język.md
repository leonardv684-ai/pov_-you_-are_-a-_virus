---
tags: [system]
---
# Język

Duży ruchomy język w [[01 Usta|ustach]], model `Workspace.język`.

- Siatka z 8 kośćmi: Nasada, Seg1-Seg6, Czubek. Podnosi się falą od nasady do czubka.
- Pełny ruch trwa **2,4 s**.
- Podniesiony dotyka podniebienia, a nad dziurą do gardła zostaje około 7 studów.
- Gracz steruje promptem „Raise / Lower tongue”, widocznym **tylko z igłą w ręce**.
- Kolizje jadą razem z kośćmi, więc po języku można chodzić.

Z dowolnego skryptu serwera:

```lua
ServerStorage.PodnoszenieJezyka:Fire(true)   -- podnieś
ServerStorage.PodnoszenieJezyka:Fire(false)  -- opuść
ServerStorage.PodnoszenieJezyka:Fire()       -- przełącz
```
