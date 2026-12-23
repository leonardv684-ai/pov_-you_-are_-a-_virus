---
tags: [archiwum, ai]
---
# Plan ciała AI

Wygenerowany przez AI prototyp całego ciała, który stał w miejscu „ludzkie ciało”. Cały pomysł przenieśliśmy do [[Mapa ciała]].

![[plan-ciala-ai.jpg]]

## Co to było
- Stojąca postać wysoka na około 1000 studów, zbudowana w punkcie (3000, 0, 0), z dala od naszej mapy.
- 20 regionów i 23 połączenia: 10 głównych, 10 odnóg, 3 przejścia wewnątrz regionów.
- Menu testowe pod klawiszem B, działające tylko w Studio.
- Proste bryły bez naszych tekstur. Miejsca na zagadki i wrogów były puste.

## Obiekty planu
- `Workspace.IAV_BodyMap` (2008 obiektów w środku)
- `ServerStorage.IAV_BodyMapBuilder`
- `StarterPlayer.StarterPlayerScripts.IAV_BodyMapClient`

## Jak przywrócić
Kod jest w folderze `plan-ciala-ai` obok tej notatki.
1. Utwórz ModuleScript `ServerStorage.IAV_BodyMapBuilder` i wklej `IAV_BodyMapBuilder.lua`.
2. W Command Bar uruchom: `require(game.ServerStorage.IAV_BodyMapBuilder:Clone()).Build()`
3. Menu testowe: LocalScript w StarterPlayerScripts z kodem `IAV_BodyMapClient.lua`.

Builder odtwarza plan od zera. Wejście do poziomu 04 było dodane osobno i nie wróci.

## Usunięcie
Wszystkie trzy obiekty usunięte ze Studia 20.12.2026. Nasze ściany, kulki i poziom 04 zostały bez zmian.
23.12.2026 mapa z menu BODY MAP znowu była w Studio (nie wiadomo, skąd wróciła), więc została usunięta drugi raz.
Usunięcie utrwala się dopiero po zapisaniu miejsca w Studio (Ctrl+S). Starszą wersję można też odzyskać z historii wersji miejsca.
