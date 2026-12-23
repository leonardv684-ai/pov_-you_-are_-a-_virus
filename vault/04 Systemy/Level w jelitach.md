---
tags: [system, level]
status: zbudowany, czeka na test
---
# Level w jelitach: „Poop Ride”

Miejsce: [[15 Jelita]]. Zespół wybrał pomysł 23.12.2026: jazda na kupie przez całe jelita, ok. 15 minut, bakterie poziomu 3 i czasem 4, nowy wirus jelitowy. Kupa ma być śmieszna i kreskówkowa, nie realistyczna, bo gra jest dla dzieci. Człowieka na toalecie nie pokazujemy.

## Przebieg
1. Gracze wsiadają na wspólną kupę („Hop on”). Kto nie zdąży, zostaje zabrany przy odjeździe.
2. **Jazda:** wszyscy razem skręcają w lewo i w prawo. Jedzenie daje punkty, kolczaste pestki je zabierają. Im większa kupa, tym szybciej jedzie i tym mniej trzeba zrobić na przystanku (do 25%).
3. **„SQUEEZE!”:** jelito się ściska. Skok, gdy duży pierścień dojdzie do małego, daje rozpęd. Spóźniony zabiera 4 punkty.
4. **Zator:** kupa się odbija („BONK!”), gracze zsiadają i robią zadanie. Potem kupa rozbija zator i jedzie dalej.
5. **Koniec:** ostatnie drzwi się otwierają i bąk wystrzeliwuje wszystkich przez długi tunel (pokój 24).

| Przystanek | Pokój | Zadanie |
| --- | --- | --- |
| 1 | sala żółci | zebrać 18 resztek |
| 2 | las kosmków | połaskotać jelito 9 razy |
| 3 | kopuły odporności | pokonać falę 14 bakterii |
| 4 | papka | przynieść kupie 9 klopsików, po jednym |
| 5 | kątnica | rozbić twardy korek (HP) |
| 6 | okrężnica prawa | „Fart piano”: powtórzyć 4 melodie na kolorowych polach |
| 7 | okrężnica lewa | przebić 20 baniek gazu |
| 8 | sucha okrężnica | przynieść 9 kropli wody |
| 9 | jaskinia polipów | złapać uciekającą złotą kukurydzę 5 razy |
| 10 | odbytnica | wytrzymać, aż uzbiera się 100% gazu. Bańki przyspieszają |

- **Wrogowie:** bakterie poziomu 3, czasem 4, i **wirus jelitowy**, który rzuca chmurą gazu. W czasie jazdy można je rozjechać.
- **Wydarzenia** na przystankach: bąk (wiatr), skurcz (podrzut), deszcz fasoli, gejzery coli. Przy pianinie ich nie ma.
- **Sala żółci** jest śliska, w **suchej okrężnicy** kupa się kruszy.
- **Śmierć:** gracz wraca do kupy. Kto zostanie daleko z tyłu, też.
- Po przejściu gracz dostaje atrybut `PrzeszedlJelita`. Zatory nie odrastają, dopóki nie wejdzie do pustych jelit ktoś, kto levelu nie przeszedł. **Nagrody nie ma**, decyduje zespół.

Zadania, liczby i kolejność zaproponował Claude, do oceny po teście.

## Technicznie
- Liczby i teksty: `ReplicatedStorage.JelitaLevelDane`. Tylko tam zmienia się trudność i czas.
- `ServerScriptService.JelitaSerwer`, `StarterPlayerScripts.JelitaKlient`, atrybuty w `ReplicatedStorage.JelitaStan`.
- Modele: `ReplicatedStorage.JelitaWzory`, zatory w `Workspace.JelitaLevel`. Budowa: `skrypty/jelita/LevelJelitBudowa.lua`.
- Spadające rzeczy, gaz i wiatr rysuje `BrzuchKlient`.
- Sprawdzone w Studio bez Play: serwer przeszedł z botem przystanki 1–5 i 6–10 aż do końca, bez błędów. Bot potrzebował ok. 11 minut, więc człowiek ok. 15.

## Do sprawdzenia w grze
- [ ] Czy jazda jest płynna i czy sterowanie działa, także na telefonie
- [ ] Czy da się trafić skok przy „SQUEEZE!”
- [ ] Czas i trudność
- [ ] Jazda w kilka osób
- [ ] Zaznaczyć humor o kupie i bąkach w ankiecie treści Robloxa

Powiązane: [[Wrogowie]] · [[Level w brzuchu]] · [[Bank pomysłów]]
