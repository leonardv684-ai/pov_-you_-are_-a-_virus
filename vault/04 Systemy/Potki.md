---
tags: [system, aktualne]
---
# Potki

Potka wygląda jak wirus: przezroczysta kula z kolorową wodą, bąbelkami i ikonką mocy, a dookoła kolce jak u gracza. Największy kolec na górze to korek. Woda ma kolor mocy: czerwona (HP), niebieska (skok), żółta (szybkość). Ikonka kręci się i powoli unosi góra-dół. Dawne słoiczki: `ServerStorage."Stare potki (kopia)"`.

| Potka (poziom 1) | Ikonka | Działanie |
| --- | --- | --- |
| Speed Potion I | żółta błyskawica | +10% szybkości na 10 s |
| Jump Potion I | niebieska strzałka | +10% wysokości skoku na 10 s |
| Health Potion I | czerwone serce | od razu leczy 10% pełnego HP (80 → 90), nigdy ponad pełne; przy pełnym HP nie da się jej wypić, potka zostaje, a w rogu widać „HP is full” |

## Poziomy
Każdy poziom ma trzy potki: Speed, Jump i Health. Kula rośnie z poziomem (skala od 0,675 do 1,01, od 22.12.2026 o 25% mniej niż wcześniej), w ręce wszystkie są tej samej wielkości (`SKALA` w `PotkiSerwer`). Szybkość i skok działają 10 s, a Health leczy od razu (nigdy ponad pełne HP).

| Poziom | Moc | Wygląd | Wraca po | Gdzie stoi (usta) |
| --- | --- | --- | --- | --- |
| I | +10% | 15 krótkich zielonych kolców | 15 s | obok spawnu |
| II | +20% | 24 jaskrawozielone kolce ze świecącymi kulkami, iskierki | 30 s | po drugiej stronie spawnu |
| III | +40% | 28 srebrnych kolców, świecąca siatka na kuli | 45 s | dalej w tym samym korytarzu |
| IV | +75% | 28 fioletowych kolców, złota siatka, 4 krążące małe wirusy | 60 s | w tym samym korytarzu, przed poziomem III |
| V | +100% | 39 złotych kolców (górne długie jak korona), biała siatka, 6 krążących małych wirusów | 90 s | za językiem |

![[potki-poziomy.jpg]]

Na zdjęciu poziom 1:

![[potki.jpg]]

## Jak działa
- Stoją w ustach obok spawnu: `Workspace.Potki`. 23.12.2026 wszystkie 15 wisiało w pustce poza ustami (nie wiadomo, kto je przesunął) i zostały odstawione według `ServerStorage."Stare potki (kopia)"`, na najbliższe wolne miejsca (część starych zajmują dziś kulki). Podnosi się je promptem „Pick up” i trafiają do ekwipunku.
- Klawisz 1 (albo 2, 3, zależnie od miejsca w ekwipunku) wyjmuje potkę, lewy przycisk myszy ją wypija. Na telefonie: dotknięcie.
- Picie trwa 2,1 s: korek luzuje się i wyskakuje, kula przechyla się do wirusa, woda ubywa, a krople i ikonka są wsysane. Są dźwięki otwierania i siorbania (oficjalne Roblox).
- Po wygranej [[Walka w nosie|walce w nosie]] stare potki znikają z ekwipunku (zdarzenie `ServerStorage.WymienPotki`), a 2 losowe leżą obok wykałaczki.
- Moc rusza dopiero po wypiciu. Schowanie potki w trakcie picia przerywa picie i potka zostaje. Po śmierci potki wypadają na ziemię (od 1.01.2027): [[Upuszczanie przedmiotów]].
- Podniesiona potka znika z ziemi dla wszystkich i wraca po 15 s, a wyższe poziomy później (tabela wyżej).
- Taka sama potka szybkości albo skoku wypita drugi raz odnawia czas, moc się nie sumuje. Różne moce działają razem.
- Wyższy poziom zastępuje działający niższy. Niższego nie da się wypić, dopóki działa wyższy (napis „Stronger potion active”), potka zostaje.
- Krótsza potka tego samego poziomu nie skraca dłuższej: nie da się jej wypić, dopóki zostało więcej czasu, niż daje (napis „Longer potion active”), potka zostaje.
- W prawym dolnym rogu widać, ile sekund zostało (na telefonie nad przyciskiem skoku, na iPadzie też).
- Skrypty: `PotkiSerwer` (podnoszenie, picie, moc), `PotkiKlient` (kręcenie ikonki i licznik), `PotkiAnimacja` (animacja picia). Kod: `skrypty/potki/`.
- Strefa `low 67 puca` w płucach uwzględnia potkę skoku.

**23.12.2026: folder `Workspace.Potki` jest pusty**, ktoś usunął potki z ust ręcznie w Studio (nie wiadomo, czy celowo). Kopia leży w `ServerStorage."Stare potki (kopia)"`. Nos, brzuch i oczy biorą wzory potek także z boksów na arenie, więc działają dalej. Lista potek w panelu admina (`AdminService`) czyta tylko `Workspace.Potki`, więc teraz jest pusta.

Zdarzenie `ServerStorage.DajPotki` (gracz, lista modeli) dodaje potki do ekwipunku i nie zabiera starych. Używa go nagroda w [[Level w oczach]].

## Boksy na zielonej arenie
Na zielonej arenie modelowania stoi 5 otwartych boksów (bez dachu i przodu) z napisami „POTION 1” do „POTION 5”: `Workspace."Boksy z potkami"`. W każdym są trzy potki jednego poziomu: Speed, Jump i Health. To działające kopie, a potki w `Workspace.Potki` zostały na swoich miejscach.

Przed nimi stoją 4 rzędy z dłuższymi wersjami: 20, 30, 40 i 60 s, każdy poziom w osobnym boksie („POTION 1 - 20s” itd.). Są tam Speed i Jump, razem 40 potek. Health nie ma dłuższych wersji, bo leczy od razu. Modele: `PotkaSpeed1_20s`, czas w atrybucie `Czas`, nazwa w grze „Speed Potion I (20s)”. Można je dostać w nagrodzie za [[Level w oczach|level w oczach]]. Nie ma ich w ustach ani w panelu admina.

Czas widać po świecących pierścieniach krążących wokół wirusa i po napisie nad potką:

| Czas | Pierścienie | Kolor |
| --- | --- | --- |
| 10 s | brak | brak |
| 20 s | 1 | miętowy |
| 30 s | 2 | pomarańczowy |
| 40 s | 3 | różowy |
| 60 s | 4 | czerwony |

Pierścień to część `Orbita` w modelu potki, więc kopiuje się razem z nią, widać go w ręce i przy piciu wpada do środka. Napis z czasem jest w folderze boksu, więc nie przenosi się do ręki. Kolory i liczbę pierścieni wybrał Claude.

## Jak dodać następną
Skopiuj model z `Workspace.Potki` i postaw gdziekolwiek. Tag `Potka` kopiuje się sam. Atrybuty modelu: `Moc`, `Poziom`, `Procent`, `Czas`, `Odnowienie`. `Poziom` to tylko oznaczenie, siłę ustawia `Procent`.

## Do potwierdzenia (wybrał Claude)
- Które trzy moce, czasy powrotu, miejsca poziomów 3–5, zastępowanie słabszej potki mocniejszą, miejsce przy spawnie, brak sumowania, brak limitu potek w ekwipunku.
