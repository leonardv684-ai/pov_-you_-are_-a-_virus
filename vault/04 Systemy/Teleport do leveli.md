---
tags: [system]
---
# Teleport do leveli

Panel do testowania, tylko dla twórcy gry. Skrypty: `ServerScriptService.TeleportSerwer` i `TeleportKlient` w środku (kopie: `skrypty/teleport/`).

- Przycisk **TELEPORT TO LEVELS** po prawej stronie ekranu (po lewej zasłaniał przepis w brzuchu) otwiera listę: Mouth, Bloodstream, Nose, Lungs, Smoker's Lung, Way to Stomach, Stomach, Eyes, Intestines.
- **Liver** jest na liście, ale szary: [[13 Wątroba]] nie jest jeszcze zbudowana.
- **SKIP THIS LEVEL >>** pomija level, w którym stoi gracz, i przenosi do następnego: usta → krwiobieg → nos → płuco 1 → płuco 2 → przełyk → brzuch → oczy → jelita → usta.

- **SKIP ROOM / PHASE >** pomija tylko kawałek levelu, w którym stoi gracz:
  - **Płuca:** cały pokój zostaje zakażony i gracz trafia do następnego. W pokoju 5 od razu zaczyna się kichanie.
  - **Nos:** trwająca faza się kończy, a w przerwie pomija się następną. Po ostatniej jest zwykła nagroda.
  - **Usta:** najpierw daje hak dentystyczny, potem usuwa cały kamień nazębny.
  - Gdy nie ma już czego pomijać (i w krwiobiegu), działa jak SKIP THIS LEVEL.

## Co daje pominięcie
| Level | Nagroda |
| --- | --- |
| Usta | hak dentystyczny, bakterie dają spokój |
| Nos | wykałaczka, brązowy wirus, +10% HP, mocniejszy strzał, 2 losowe potki |
| Płuco 2 | podwójny skok, co trzeci strzał podwójny |
| Brzuch | skrobak poziomu 2 |

Pominięcie całego levelu dotyczy tylko tego gracza. Pominięcie pokoju, fazy albo kamienia działa dla wszystkich na serwerze.

## Kto ma panel
- Lista `WLASCICIELE` w `TeleportSerwer`, po numerze konta (UserId), a nie po nazwie. Jest na niej tylko twórca gry.
- Serwer wkłada okno razem ze zdarzeniem tylko do ekranu właściciela, więc inni gracze nie mają czego użyć.
- Teleport do nosa rusza walkę w nosie tak samo, jak zwykłe wejście.

## Nowy level
Dopisać go w `LEVELE` i w funkcji `gdzie` w `TeleportSerwer` oraz w `LISTA` w `TeleportKlient`. Pomijanie kawałka: `BindableFunction` w skrypcie levelu (np. `PominPokoj`) i `pominEtap` w `TeleportSerwer`.

## Latanie (przycisk FLY)
Przycisk **FLY** na środku u góry ekranu, na wysokości paska Roblox. Skrypt: `FlyKlient` w `TeleportGui` (kopia: `skrypty/teleport/FlyKlient.lua`), więc ma go tylko twórca gry.

- Pierwsze kliknięcie: wirus lata i przenika przez ściany, przycisk robi się zielony (**FLY: ON**). Drugie: wszystko wraca do normy.
- Leci tam, gdzie patrzy kamera, 60 studów na sekundę (`PREDKOSC`). Spacja: w górę, lewy Ctrl: w dół.
- Latanie nie daje nieśmiertelności: wrogowie i kwas dalej zabierają HP. Śmierć wyłącza latanie.
- W czasie latania nie działa przycisk wiatru w płucach, a w czasie lotu z wiatrem nie da się włączyć FLY.
