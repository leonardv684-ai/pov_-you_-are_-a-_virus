---
tags: [region]
numer: 11
id: Eyes
typ: poboczna
status: level zbudowany, czeka na test
---
# 11 Oczy

**Skąd:** [[02 Nos]] (przejście za pomarańczowym kamieniem na samej górze, skrobak poziomu 2 z [[06 Żołądek|brzucha]])
**Dokąd:** powrót do nosa. Potem ma się otworzyć droga do [[15 Jelita|jelit]]
**Wysokość podłogi w planie AI:** Y = 920 (stopy = 0, czubek głowy ≈ 1000)

## Stan w naszej grze
`Workspace.Oczy`: dwoje ogromnych oczu i 22 mniejsze pokoje, na wzór przekroju oka ze zdjęcia od zespołu. **Podłoga jest wszędzie płaska i na jednej wysokości** (Y = 112), bo jest tu [[Level w oczach]]. Muzyka: `OczyMuzyka`, "Gentle Wonder" (9046434583), cicha i spokojna, bo poprzednia brzmiała jak przed walką. Wybrał Claude po pomiarze głośności, bez słuchania.

### Wielkie sale (po jednej na każde oko)
| Sala | Nazwa w danych | Co tam jest ze zdjęcia |
| --- | --- | --- |
| oczodół, ok. 200 studów szerokości | Behind the right / left eye | czerwone mięśnie, żółty nerw wzrokowy z odnogami i zwojem, tłuszcz z [[Kulki\|kulek]], biała gałka |
| wnętrze gałki, 144 study średnicy | Inside the right / left eye | siatkówka z naczyniami, tarcza nerwu, plamka, czopki i pręciki, soczewka |
| przednia komora | The front of the right / left eye | niebieska tęczówka, źrenica i świecąca rogówka |

Do gałki wchodzi się otworem pod nerwem, a do przedniej komory przejściem pod źrenicą.

### Mniejsze pokoje
| Pokój | Nazwa w danych | Gdzie |
| --- | --- | --- |
| 00 kanał łzowy | The tear duct | pierwszy za nosem |
| 01 sala nerwów | The nerve crossing | środek, krzyżują się tu nerwy; wejścia do obu oczodołów |
| 02 do 05 | The tear gland, The blood vessel room, The bone cave, The dark room | rząd między oczami; 02, 03 i 04 mają wejścia do obu oczodołów, 05 to ślepy koniec |
| 06, 07, 08, 12 | The muscle room, The fat room, The color room, The honey room | rząd z boku prawego oka; 06, 07 i 08 mają wejścia do oczodołu |
| 13 do 16 | The branch room, The knot room, The green room, The pearl room | drugi rząd po prawej, każdy połączony z sąsiadami i z pierwszym rzędem |
| 09, 10, 11, 17 | The nerve room, The brown room, The night room, The salt room | rząd z boku lewego oka; 09, 10 i 11 mają wejścia do oczodołu |
| 18 do 21 | The violet room, The rust room, The iris room, The quiet room | drugi rząd po lewej, każdy połączony z sąsiadami i z pierwszym rzędem |

- Materiały: prawie każdy pokój ma inny (lód, marmur, tkanina, skóra, piasek, trawa, sól i inne). Stara czerwona tekstura jest tylko w 01, 03, 13 i w tunelu z nosa. Zmienia się je w tabeli `POKOJE` na końcu `WygladOczu`.
- Nazwy, środki i promienie pokoi: `ReplicatedStorage.OczyDane`. `Dane.gdzie(punkt)` mówi, w którym miejscu jest gracz, `Dane.punkt(u, w, y)` daje miejsce na mapie. Nazwy nie pokazują się jeszcze na ekranie.
- Skrypty: `skrypty/oczy`. `BudowaOczu` **kasuje całe oczy** i buduje od nowa. `WygladOczu` odnawia same ozdoby (modele `ozdoby`).
- Stara komora za kamieniem: `ServerStorage."Komora przed otwarciem oczu (kopia)"`.
- Do testów: Eyes w zakładce Teleport w [[Panel admina|panelu admina]].
- Niewidzialna blokada zaraz za kamieniem (zepsuta kolizja komory) jest usunięta.
- Sprawdzone w Studio: do każdego pokoju da się dojść z nosa, brak dziur na zewnątrz.

## Przejście w górę do uszu
Z zachodniej ściany pokoju 05 (The dark room) tunel wznosi się o 24 study. Na szczycie jest fioletowy kamień na skrobak poziomu 3 ([[Kamień nazębny]]), a za nim zamknięta komora, do której dołączymy [[12 Ucho wewnętrzne|uszy]].
- Model: `Workspace.Oczy."przejscie do uszu"`, skrypt `skrypty/oczy/PrzejscieDoUszu.lua`, uruchomić po każdym `BudowaOczu`.
- 31.12.2026 oczy zbudowane od nowa, bo zniknęły z mapy. Wycięcie otworu w gotowej ścianie pokoju 21 zalało jego kolizję, więc tę ścianę trzeba ciąć za jednym razem, razem z tunelami. Po budowie sprawdzić, czy da się wejść do każdego pokoju.

## Dwa zamknięte przejścia na potem
Zachodnia ściana pokoi 16 (The pearl room) i 21 (The quiet room). To krótkie ślepe tunele zatkane czerwonym strupem z kulek. Nic ich jeszcze nie niszczy: zespół wymyśli, czym się je rozwala i dokąd prowadzą.
- Model: `Workspace.Oczy."przejscia na potem"`. Usunięcie części `zatyczka` otwiera przejście.
- Skrypt: `skrypty/oczy/PrzejsciaNaPotem.lua`, uruchomić po każdym `BudowaOczu`.

## Do sprawdzenia w grze
- [ ] Przejście przez kamień, komorę i kanał łzowy
- [ ] Wygląd obu oczu z wysokości gracza i jasność
- [ ] Kamera w przejściach między pokojami
- [ ] Płynność na telefonie (ok. 7000 części)

## Do potwierdzenia (wybrał Claude)
Liczba, tematy i nazwy mniejszych pokoi, niebieska tęczówka, skala.

## Co było w planie AI
- Dwie gałki oczne z tęczówką i źrenicą, kładka między nimi.

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
