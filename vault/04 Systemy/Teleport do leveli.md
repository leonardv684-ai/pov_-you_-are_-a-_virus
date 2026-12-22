---
tags: [system]
---
# Teleport do leveli

Panel do testowania, tylko dla twórcy gry. Skrypty: `ServerScriptService.TeleportSerwer` i `TeleportKlient` w środku (kopie: `skrypty/teleport/`).

- Przycisk **TELEPORT TO LEVELS** po lewej stronie ekranu otwiera listę: Mouth, Bloodstream, Nose, Lungs, Smoker's Lung, Way to Stomach.
- **Liver** jest na liście, ale szary: [[13 Wątroba]] nie jest jeszcze zbudowana.
- **SKIP THIS LEVEL >>** pomija level, w którym stoi gracz, i przenosi do następnego: usta → krwiobieg → nos → płuco 1 → płuco 2 → przełyk → usta.

## Co daje pominięcie
| Level | Nagroda |
| --- | --- |
| Usta | hak dentystyczny, bakterie dają spokój |
| Nos | wykałaczka, brązowy wirus, +10% HP, mocniejszy strzał, 2 losowe potki |
| Płuco 2 | podwójny skok |

Pominięcie dotyczy tylko tego gracza. Walka w nosie i zakażanie płuc dla innych trwają bez zmian.

## Kto ma panel
- Lista `WLASCICIELE` w `TeleportSerwer`, po numerze konta (UserId), a nie po nazwie. Jest na niej tylko twórca gry.
- Serwer wkłada okno razem ze zdarzeniem tylko do ekranu właściciela, więc inni gracze nie mają czego użyć.
- Teleport do nosa rusza walkę w nosie tak samo, jak zwykłe wejście.

## Nowy level
Dopisać go w `LEVELE` i w funkcji `gdzie` w `TeleportSerwer` oraz w `LISTA` w `TeleportKlient`.
