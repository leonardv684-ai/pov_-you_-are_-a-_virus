---
tags: [region]
numer: 15
id: Intestines
typ: poboczna
status: level zbudowany, czeka na test
---
# 15 Jelita

**Skąd:** [[06 Żołądek]]. **Przejście jest zamknięte ścianą**, najpierw trzeba przejść [[11 Oczy|oczy]]
**Dokąd:** pokój 24, długi tunel z obręczami, do którego wystrzeliwuje koniec levelu. Dalej na razie nic nie ma

## Stan w naszej grze
`Workspace.Jelita`: 23 połączone pokoje na wzór zdjęcia anatomicznego od zespołu. W środku jelito cienkie, dookoła grube. Każdy pokój ma inny kolor i materiał. Level: [[Level w jelitach]].

| Pokój | Nazwa w grze | Co tam jest |
| --- | --- | --- |
| 01 dwunastnica | The duodenum | wejście z brzucha |
| 02 sala żółci | The bile pool | zielona żółć i żółty sok trzustkowy ciekną z dwóch otworów |
| 03 jelito czcze | The first loop | czerwona sala z kosmkami |
| 04 niski tunel | The low tunnel | fioletowy, gęste fałdy |
| 05 las kosmków | The villi forest | wielkie kosmki jak drzewa, rozwidlenie |
| 06, 07 zwoje | The twisted loop, The narrow loop | kręte rury |
| 08 kopuły odporności | The defense domes | jasne kopuły z komórkami |
| 09 papka | The food mush | kałuże i kawałki jedzenia |
| 10 ostatni zwój | The last loop | kręta rura do jelita grubego |
| 11 kątnica | The cecum | brązowa sala z błotem |
| 12 wyrostek | The appendix | zielony ślepy zaułek |
| 13, 14 | The climbing colon, The right bend | rampy w górę |
| 15 okrężnica prawa | The bacteria garden | kolorowe dobre bakterie |
| 16 okrężnica środek | The big hallway | długi czerwony korytarz |
| 17 okrężnica lewa | The gas tunnel | bańki gazu |
| 18, 19 | The left bend, The falling colon | rampy w dół |
| 20 sucha okrężnica | The dry colon | piaskowe grudki |
| 21 esica | The S bend | zakręt |
| 22 jaskinia polipów | The polyp cave | niebieska, polipy jak grzybki |
| 23 odbytnica | The last room | sine żyły i zamknięty zwieracz |
| 24 wyjście | The way out | tunel z kolorowymi obręczami i jasną komorą na końcu |

- **Muzyka:** `JelitaMuzyka`, „Tread Carefully” (APM Music, wersje A i B na zmianę): szarpane, skradające się smyczki w stylu [[03 Płuca|płuc]]. Utwór wybrał Claude po opisie i pomiarze brzmienia, bez słuchania.
- Nazwy, zakresy i miejsca odrodzenia: `ReplicatedStorage.JelitaDane`. Kto zginie, wraca do tego samego pokoju (`PlucaSerwer`).
- Skrypty: `skrypty/jelita`. `BudowaJelit` **kasuje całe jelita** i buduje od nowa. `WygladJelit` odnawia same kolory i ozdoby (modele `ozdoby`).
- Po rozpuszczeniu gumy otwiera się korytarz, a na jego końcu stoi ściana `Workspace.Brzuch."zapora do jelit"`. Rozwala ją czerwone plucie po oczach ([[Level w brzuchu]]), a `BrzuchDane.JELITA_OTWARTE = true` usuwa ją od razu. Do testów: Intestines w zakładce Teleport w [[Panel admina|panelu admina]].
- Guma nie odrasta po przejściu: [[Level w brzuchu]].
- Sprawdzone w Studio: brak dziur, do każdego pokoju da się dojść od tunelu.

## Do sprawdzenia w grze
- [ ] Wygoda ramp i zwojów, kamera w wąskich rurach
- [ ] Odrodzenie w tym samym pokoju
- [ ] Muzyka: czy pasuje i czy nie jest za głośna
- [ ] Płynność na telefonie (ok. 4600 części)

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
