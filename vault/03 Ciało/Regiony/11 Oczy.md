---
tags: [region]
numer: 11
id: Eyes
typ: poboczna
status: wnętrze gotowe, bez zadań
---
# 11 Oczy

**Skąd:** [[02 Nos]] (przejście za pomarańczowym kamieniem na samej górze, skrobak poziomu 2 z [[06 Żołądek|brzucha]])
**Dokąd:** powrót do nosa. Potem ma się otworzyć droga do [[15 Jelita|jelit]]
**Wysokość podłogi w planie AI:** Y = 920 (stopy = 0, czubek głowy ≈ 1000)

## Stan w naszej grze
`Workspace.Oczy`: dwoje ogromnych oczu i 12 mniejszych pokoi, na wzór przekroju oka ze zdjęcia od zespołu. **Podłoga jest wszędzie płaska i na jednej wysokości** (Y = 112), bo zespół zrobi z tego level. Nie ma jeszcze zadań, wrogów ani muzyki.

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
| 06 do 08 | The muscle room, The fat room, The color room | rząd z boku prawego oka, każdy z wejściem do oczodołu |
| 09 do 11 | The nerve room, The brown room, The night room | rząd z boku lewego oka, każdy z wejściem do oczodołu |

- Nazwy, środki i promienie pokoi: `ReplicatedStorage.OczyDane`. `Dane.gdzie(punkt)` mówi, w którym miejscu jest gracz, `Dane.punkt(u, w, y)` daje miejsce na mapie. Nazwy nie pokazują się jeszcze na ekranie.
- Skrypty: `skrypty/oczy`. `BudowaOczu` **kasuje całe oczy** i buduje od nowa. `WygladOczu` odnawia same ozdoby (modele `ozdoby`).
- Stara komora za kamieniem: `ServerStorage."Komora przed otwarciem oczu (kopia)"`.
- Do testów: przycisk EYES w [[Teleport do leveli|panelu twórcy]].
- Sprawdzone w Studio: do każdego pokoju da się dojść z nosa, brak dziur na zewnątrz.

## Do sprawdzenia w grze
- [ ] Przejście przez kamień, komorę i kanał łzowy
- [ ] Wygląd obu oczu z wysokości gracza i jasność
- [ ] Kamera w przejściach między pokojami
- [ ] Płynność na telefonie (ok. 5400 części)

## Do potwierdzenia (wybrał Claude)
Liczba, tematy i nazwy mniejszych pokoi, niebieska tęczówka, skala.

## Co było w planie AI
- Dwie gałki oczne z tęczówką i źrenicą, kładka między nimi.

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
