---
tags: [system, aktualne]
---
# Potki

Słoiczek z kolorową wodą, bąbelkami i ikonką mocy w środku. Woda ma kolor mocy: czerwona (HP), niebieska (skok), żółta (szybkość). Ikonka kręci się i powoli unosi góra-dół. Wygląd wzięty z naszych szkiców `potkanahp`, `PotkaNaJumpa` i `Blyskawica`.

| Potka (poziom 1) | Ikonka | Działanie |
| --- | --- | --- |
| Speed Potion I | żółta błyskawica | +10% szybkości na 10 s |
| Jump Potion I | niebieska strzałka | +10% wysokości skoku na 10 s |
| Health Potion I | czerwone serce | od razu leczy 10% pełnego HP (80 → 90), nigdy ponad pełne; przy pełnym HP nie da się jej wypić, potka zostaje, a w rogu widać „HP is full” |

## Poziomy
Każdy poziom ma trzy potki: Speed, Jump i Health. Słoik na ziemi ma od 1,5 studa wysokości (poziom I) do 3,3 (poziom V, z aureolą), w ręce wszystkie są tej samej wielkości (`SKALA` w `PotkiSerwer`). Szybkość i skok działają 10 s, a Health leczy od razu (nigdy ponad pełne HP).

| Poziom | Moc | Wygląd | Wraca po | Gdzie stoi (usta) |
| --- | --- | --- | --- | --- |
| I | +10% | prosty słoiczek, ciemne wieczko | 15 s | obok spawnu |
| II | +20% | złoto, żebra, klejnot, iskierki | 30 s | po drugiej stronie spawnu |
| III | +40% | srebro, świecące paski, kryształy przy podstawie | 45 s | dalej w tym samym korytarzu |
| IV | +75% | fiolet i złoto, korona, 4 krążące kryształy | 60 s | w tym samym korytarzu, przed poziomem III |
| V | +100% | biel i złoto, duża korona z perłami, aureola, 6 krążących kryształów | 90 s | za językiem |

![[potki-poziomy.jpg]]

Na zdjęciu poziom 1:

![[potki.jpg]]

## Jak działa
- Stoją w ustach obok spawnu: `Workspace.Potki`. Podnosi się je promptem „Pick up” i trafiają do ekwipunku.
- Klawisz 1 (albo 2, 3, zależnie od miejsca w ekwipunku) wyjmuje potkę, lewy przycisk myszy ją wypija. Na telefonie: dotknięcie.
- Picie trwa 2,1 s: korek luzuje się i wyskakuje, słoik przechyla się do wirusa, woda ubywa, a krople i ikonka są wsysane. Są dźwięki otwierania i siorbania (oficjalne Roblox).
- Po wygranej [[Walka w nosie|walce w nosie]] stare potki znikają z ekwipunku i gracz dostaje 2 losowe (zdarzenie `ServerStorage.WymienPotki`).
- Moc rusza dopiero po wypiciu. Schowanie potki w trakcie picia przerywa picie i potka zostaje. Po śmierci potki z ekwipunku przepadają.
- Podniesiona potka znika z ziemi dla wszystkich i wraca po 15 s, a wyższe poziomy później (tabela wyżej).
- Taka sama potka szybkości albo skoku wypita drugi raz odnawia czas, moc się nie sumuje. Różne moce działają razem.
- Wyższy poziom zastępuje działający niższy. Niższego nie da się wypić, dopóki działa wyższy (napis „Stronger potion active”), potka zostaje.
- W prawym dolnym rogu widać, ile sekund zostało (na telefonie nad przyciskiem skoku).
- Skrypty: `PotkiSerwer` (podnoszenie, picie, moc), `PotkiKlient` (kręcenie ikonki i licznik), `PotkiAnimacja` (animacja picia). Kod: `skrypty/potki/`.
- Strefa `low 67 puca` w płucach uwzględnia potkę skoku.

## Jak dodać następną
Skopiuj model z `Workspace.Potki` i postaw gdziekolwiek. Tag `Potka` kopiuje się sam. Atrybuty modelu: `Moc`, `Poziom`, `Procent`, `Czas`, `Odnowienie`. `Poziom` to tylko oznaczenie, siłę ustawia `Procent`.

## Do potwierdzenia (wybrał Claude)
- Które trzy moce, czasy powrotu, miejsca poziomów 3–5, zastępowanie słabszej potki mocniejszą, miejsce przy spawnie, brak sumowania, brak limitu potek w ekwipunku.
