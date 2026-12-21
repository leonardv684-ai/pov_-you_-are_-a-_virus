---
tags: [region]
numer: 04
id: Bloodstream
typ: główna
status: zbudowany, czeka na test
---
# 04 Krwiobieg

**Skąd:** [[01 Usta]] (za deskami) **Dokąd:** [[02 Nos]]

## Stan w naszej grze (20.12.2026)
Naczynie prowadzi z ust do nosa. Wcześniej było krótką otwartą rynną (`Zjezdzalnia zyly`, ok. 330 studów). Teraz środek zastąpiło **zamknięte naczynie z pętlą na zachód**, a cała trasa ma ok. 1130 studów. Początek i koniec rynny zostały na miejscu.

Gracz idzie **pod prąd**, więc mija części w kolejności odwrotnej do krwi:

1. **Żyła** (ciemna, fioletowa): 3 zastawki z dwoma płatkami. Otwierają się i zamykają z biciem serca, przejście tylko przy otwartych.
2. **Zatoka z osoczem**: szerokie naczynie, dno zalane bursztynowym osoczem. Przechodzi się po tratwach z wielkich krwinek. Kto wpadnie, tego osocze znosi na początek zatoki.
3. **Skrzep**: stos zlepionych krwinek w sieci fibryny, trzeba się po nim wspiąć.
4. **Kapilara**: wąska rurka, krwinki idą gęsiego i tu oddają tlen.
5. **Tętnica** (jasna): biała krwinka patroluje tam i z powrotem. Dwie boczne odnogi (`wneka`) to kryjówki.

## Zasady wyglądu
- Ściany z naszego elementu `Zjezdzalnia zyly` (przekrój [[Ściana w nosie]]): dwie połówki = rura. Wnęki zamknięte [[Kulki|kulką]].
- Tekstura ciała jako materiał `MaterialService."Sciana naczynia"`: jeden materiał zamiast 6 tekstur na kawałek. Kolor zależy od odcinka.
- W naczyniu klient zmienia światło na ciepłe (bez niebieskiej mgły nieba) i lekko pulsuje z sercem. Po wyjściu wraca poprzednie.
- Podłoga (`Krwiobieg.Podloga`) jest płaska: szerokie, poziome stopnie po ok. 0,4 studa w kolorze naczynia. Gracz nigdy nie stoi na pochyłym. Duża przyczepność.
- Nos jest zamknięty w niewidzialnym pudle (`Krwiobieg.Zapory`: boki, góra i dół), jedyny otwór to koniec rury. Druga ściana stoi przy wejściu (z = 107). Przy zmianie trasy albo rozbudowie nosa trzeba je przesunąć.
- Serwer pilnuje drogi (`KrwiobiegSerwer`): gracz musi zaliczyć po kolei 4 punkty w rurze (s = 250, 480, 650, 850). Kto znajdzie się w nosie bez nich, wraca na początek rury, także po teleporcie. Po śmierci liczy się od nowa. Do testów można to wyłączyć atrybutem `NosBezRury` = true na Workspace.
- W kulkach i płycie `Floor` z ust wycięty tunel na rurę. Oryginały: `ServerStorage."Stary krwiobieg (kopia)"`.

## Gdzie co jest
`Workspace.Krwiobieg` (ściany, podłoga, zapory, skrzep, światła, osocze), `ReplicatedStorage.KrwiobiegDane` (trasa, strefy, tętno, ustawienia), `KrwiobiegWzory`, `ServerScriptService.KrwiobiegSerwer`, `StarterPlayerScripts.KrwiobiegKlient`. Komórki: [[Krwinki]].

## Osobny poziom AI
Nadal istnieje [[Poziom 04 Krwiobieg]] (nieruszany).

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
