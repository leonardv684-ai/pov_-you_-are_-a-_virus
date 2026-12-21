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

![[potki.jpg]]

## Jak działa
- Stoją w ustach obok spawnu: `Workspace.Potki`. Podnosi się je promptem „Pick up” i trafiają do ekwipunku.
- Klawisz 1 (albo 2, 3, zależnie od miejsca w ekwipunku) wyjmuje potkę, lewy przycisk myszy ją wypija. Na telefonie: dotknięcie.
- Picie trwa 2,1 s: korek luzuje się i wyskakuje, słoik przechyla się do wirusa, woda ubywa, a krople i ikonka są wsysane. Są dźwięki otwierania i siorbania (oficjalne Roblox).
- Moc rusza dopiero po wypiciu. Schowanie potki w trakcie picia przerywa picie i potka zostaje. Po śmierci potki z ekwipunku przepadają.
- Podniesiona potka znika z ziemi dla wszystkich i wraca po 15 s.
- Potka szybkości albo skoku wypita drugi raz odnawia czas, moc się nie sumuje. Różne potki działają razem.
- W prawym dolnym rogu widać, ile sekund zostało (na telefonie nad przyciskiem skoku).
- Skrypty: `PotkiSerwer` (podnoszenie, picie, moc), `PotkiKlient` (kręcenie ikonki i licznik), `PotkiAnimacja` (animacja picia). Kod: `skrypty/potki/`.
- Strefa `low 67 puca` w płucach uwzględnia potkę skoku.

## Jak dodać następną
Skopiuj model z `Workspace.Potki` i postaw gdziekolwiek. Tag `Potka` kopiuje się sam. Atrybuty modelu: `Moc`, `Poziom`, `Procent`, `Czas`, `Odnowienie`. `Poziom` to tylko oznaczenie, siłę ustawia `Procent`.

## Do potwierdzenia (wybrał Claude)
- Które trzy moce, 15 s do powrotu, miejsce przy spawnie, brak sumowania, brak limitu potek w ekwipunku.
