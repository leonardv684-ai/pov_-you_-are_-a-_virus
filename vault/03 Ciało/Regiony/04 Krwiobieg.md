---
tags: [region]
numer: 04
id: Bloodstream
typ: główna
status: zbudowany, czeka na test
---
# 04 Krwiobieg

**Skąd:** [[01 Usta]] (za [[Kamień nazębny|kamieniem nazębnym]]) **Dokąd:** [[02 Nos]]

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
- Podłoga jest gładka, bez schodków (decyzja użytkownika: schodki były brzydkie i szarpały przy chodzeniu). `Krwiobieg.Podloga` to niewidzialna kolizja, `Krwiobieg."Podloga wyglad"` to sklejony wygląd bez kolizji. Przed ślizganiem chroni hamulec w wirusie: [[Postać wirusa]].
- **Skrzep ma być widoczny** (decyzja użytkownika): na odcinku s 541–583 nie ma wyglądu podłogi. Wierzch to martwe krwinki i nitki fibryny z `Krwiobieg."Skrzep wierzch"`, bez kolizji. Gracz idzie po niewidzialnej, równej drodze z `Krwiobieg.Podloga`.
- Do nosa prowadzi tylko rura. Resztę zamykają widoczne ściany z teksturą ciała (`Krwiobieg."Sciany z ciala"`: wejście, nos, bok, zachód) z okrągłym otworem na rurę. Wygląd nie ma kolizji, zatrzymują niewidzialne bloki w `Krwiobieg.Zapory`, które zamykają nos także od góry i od dołu. Przy zmianie trasy trzeba przesunąć jedno i drugie.
- Gracza nigdy nie cofamy na początek rury: decyzja użytkownika, blokuje tylko ściana.
- **Sala wejściowa** (`Krwiobieg."Sala wejsciowa"`): za kamieniem nazębnym jest krótki korytarz i okrągła sala z podjazdem do rury. Ozdoby: wieńce kulek, żyłki, świecące pęcherzyki, leżące krwinki. Krwinki z rury gasną na podjeździe (`GASNIE_OD`, `GASNIE_DO` w `KrwiobiegKlient`). Dolna część starej rynny jest pod podłogą sali i nikt jej nie widzi. Oryginały przyciętych elementów: `ServerStorage."Stary przedsionek (kopia)"`.
- **Bulgotanie:** `StarterPlayerScripts.KrwiobiegDzwiek` gra bąbelki (dźwięki 9112752570 i 9112752575, Pro Sound Effects) od korytarza za kamieniem aż do wyjścia do nosa. Głośność: `GLOSNOSC` w skrypcie. Po przesunięciu sali popraw `SALA_MIN` i `SALA_MAX`.
- **Krwinki nie wchodzą w ściany:** `wNaczyniu` w `KrwiobiegKlient` trzyma je w środku rury, a wysokość podłogi mierzy promieniem. Gdy przy graczu brakuje miejsca, krwinka blednie zamiast wjechać w ścianę. Brzegi bocznych wnęk są wpisane w `WNEKI`.
- **Kołnierz wylotu:** `Sciany z ciala/kolnierz wylotu` zamyka szparę między sufitem rury a wieńcem kulek przy wyjściu do nosa. Otwór ma promień 5,15, więc przejście jest wolne.
- Przed wycinaniem czegokolwiek sprawdź, czy ten sam element nie jest podłogą gdzie indziej (wielkie kulki spod ust sięgają aż tutaj).
- Ściany stojące w jednej płaszczyźnie muszą być odsunięte od siebie (co najmniej 0,5 studa). Gdy leżą dokładnie na sobie, obraz migocze i ściana wygląda, jakby się trzęsła.
- W kulkach i płycie `Floor` z ust wycięty tunel na rurę. Oryginały: `ServerStorage."Stary krwiobieg (kopia)"`.

## Gdzie co jest
`Workspace.Krwiobieg` (ściany, podłoga, zapory, skrzep, światła, osocze), `ReplicatedStorage.KrwiobiegDane` (trasa, strefy, tętno, ustawienia), `KrwiobiegWzory`, `ServerScriptService.KrwiobiegSerwer`, `StarterPlayerScripts.KrwiobiegKlient`. Komórki: [[Krwinki]].

## Osobny poziom AI
Nadal istnieje [[Poziom 04 Krwiobieg]] (nieruszany).

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
