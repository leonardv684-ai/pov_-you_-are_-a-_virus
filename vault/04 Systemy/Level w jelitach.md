---
tags: [system, level]
status: zbudowany, czeka na test
---
# Level w jelitach: „Poop Ride”

Miejsce: [[15 Jelita]]. Pomysł zespołu z 23.12.2026: jazda na kupie przez całe jelita, **ok. 25 minut**, bakterie poziomu 3 i czasem 4, nowy wirus jelitowy, a po drodze trzeba **zakażać jelita**, nie tylko zbierać. Kupa ma być śmieszna i kreskówkowa, nie realistyczna, bo gra jest dla dzieci. Człowieka na toalecie nie pokazujemy.

Po teście zespół odrzucił: colę, łaskotanie i skoki przy „SQUEEZE!”, bo nie miały sensu. Każde zadanie ma być zrozumiałe dla wirusa w jelitach.

## Przebieg
1. Gracze wsiadają na wspólną kupę („Hop on”). Kto nie zdąży, zostaje zabrany przy odjeździe.
2. **Jazda:** wszyscy razem skręcają w lewo i w prawo. Jedzenie powiększa kupę, kolczaste pestki ją zmniejszają. Rozjechana różowa komórka zostaje zakażona i daje rozpęd. Niczego nie trzeba naciskać.
3. **Zator:** kupa się odbija („BONK!”), gracze zsiadają.
4. **Przystanek:** trzeba zrobić zadanie **i zakazić różowe komórki** (przytrzymać „Infect”), zwykle 4–7. Zakażone robią się zielone i zostają do końca. Komórki rozjechane w drodze odejmują do 3.
5. Pasek „INTESTINES INFECTED” rośnie o 10% za przystanek.
6. **Koniec:** gaz otwiera ostatnie drzwi i wystrzeliwuje wszystkich przez długi tunel (pokój 24). Jelita są zakażone w 100%.

| Przystanek | Pokój | Zadanie |
| --- | --- | --- |
| 1 | sala żółci | zebrać 26 resztek |
| 2 | las kosmków | zakazić 11 żółtych nerwów, żeby jelito popchnęło kupę |
| 3 | kopuły odporności | pokonać 24 dobre bakterie |
| 4 | papka | przynieść 13 klopsików, po jednym |
| 5 | kątnica | rozbić twardy korek (HP) |
| 6 | okrężnica prawa | stać na 4 koloniach dobrych bakterii, aż każda się zakazi (po 22 s) |
| 7 | okrężnica lewa | przebić 32 bańki gazu |
| 8 | sucha okrężnica | przynieść 13 kropli wody |
| 9 | jaskinia polipów | złapać i zakazić 8 białych komórek, które biegną po pomoc |
| 10 | odbytnica | wytrzymać, aż uzbiera się 100% gazu |

Duża kupa zmniejsza zadanie do 25%.

- **Wrogowie:** bakterie poziomu 3, czasem 4, i **wirus jelitowy**: nadyma się przez sekundę (zielony pas pokazuje drogę), pędzi prosto na własnym gazie, odrzuca trafionych w bok (7 HP) i zostawia za sobą chmury gazu. Zespół nie chciał rzucania kulką jak w brzuchu. Liczby: `SZARZA`. W czasie jazdy można je rozjechać.
- **Wydarzenia** na przystankach: pęd gazu (wiatr), jedzenie spadające z żołądka, gaz wybuchający z podłogi, „THE BODY FOUND YOU!” (dodatkowe bakterie).
- **Na kupie podwójny skok nie działa** (`PlucaKlient`), wcześniej szarpał całą kupą.
- **Sala żółci** jest śliska, w **suchej okrężnicy** kupa się kruszy.
- **Kupa może się skończyć:** każda kolczasta pestka odłupuje kawałek (6 punktów). Gdy nic nie zostanie, wszyscy giną i zaczynają jazdę od ostatniego przystanku z tyloma punktami, z iloma ruszyli.
- **Na końcu kupa musi mieć 120 punktów.** Po teście zespołu było za łatwo (ok. 300 punktów na końcu), więc jedzenie na trasie daje 1 punkt zamiast 2, jest go mniej, a kamieni więcej. Według obliczeń średni gracz dojeżdża z ok. 150. Za małą wystrzał rozrywa, wszyscy giną i ostatni przystanek zaczyna się od nowa. Kto ma za mało, znajdzie w ostatnim pokoju jedzenie. Decyzja zespołu, liczby wybrał Claude (`KUPA` w `JelitaLevelDane`).
- **Zwykła śmierć:** gracz wraca do kupy. Kto zostanie daleko z tyłu, też.
- Po przejściu gracz dostaje atrybut `PrzeszedlJelita`. Zatory nie odrastają, dopóki nie wejdzie do pustych jelit ktoś, kto levelu nie przeszedł. **Nagrody nie ma**, decyduje zespół.

Zadania, liczby i kolejność zaproponował Claude, do oceny po teście.

## Technicznie
- Liczby i teksty: `ReplicatedStorage.JelitaLevelDane`. Tylko tam zmienia się trudność i czas.
- `ServerScriptService.JelitaSerwer`, `StarterPlayerScripts.JelitaKlient`, atrybuty w `ReplicatedStorage.JelitaStan`.
- Modele: `ReplicatedStorage.JelitaWzory`, zatory w `Workspace.JelitaLevel`. Budowa: `LevelJelitBudowa.lua`, potem `ModeleZakazania.lua` (oba w `skrypty/jelita`).
- Spadające rzeczy, gaz i wiatr rysuje `BrzuchKlient`.
- Sprawdzone w Studio bez Play: serwer przeszedł z botem cały level bez błędów. Bot potrzebował 15,6 minuty najkrótszą drogą, dla człowieka to szacunkowo ok. 25.

## Do sprawdzenia w grze
- [ ] Czy jazda jest płynna i czy sterowanie działa, także na telefonie
- [ ] Czy wiadomo, co robić na każdym przystanku
- [ ] Wygląd komórek, nerwów i kolonii (nieobejrzane)
- [ ] Czas i trudność
- [ ] Jazda w kilka osób
- [ ] Zaznaczyć humor o kupie i bąkach w ankiecie treści Robloxa

Powiązane: [[Wrogowie]] · [[Level w brzuchu]] · [[Bank pomysłów]]
