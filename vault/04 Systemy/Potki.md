---
tags: [system, aktualne]
---
# Potki

Słoiczek z ikonką mocy w środku. Ikonka kręci się i powoli unosi góra-dół. Wygląd wzięty z naszych szkiców `potkanahp`, `PotkaNaJumpa` i `Blyskawica`.

| Potka (poziom 1) | Ikonka | Działanie |
| --- | --- | --- |
| Speed Potion I | żółta błyskawica | +10% szybkości na 10 s |
| Jump Potion I | niebieska strzałka | +10% wysokości skoku na 10 s |
| Health Potion I | czerwone serce | +10% maksymalnego HP na 10 s (100 → 110) |

![[potki.jpg]]

## Jak działa
- Stoją w ustach obok spawnu: `Workspace.Potki`. Pije się promptem „Drink”.
- Po wypiciu potka znika dla wszystkich i wraca po 15 s.
- Ta sama potka wypita drugi raz odnawia czas, moc się nie sumuje. Różne potki działają razem.
- Na dole ekranu widać, ile sekund zostało.
- Skrypty: `PotkiSerwer` (moc), `PotkiKlient` (animacja i licznik). Kod: `skrypty/potki/`.
- Strefa `low 67 puca` w płucach uwzględnia potkę skoku.

## Jak dodać następną
Skopiuj model z `Workspace.Potki` i postaw gdziekolwiek. Tag `Potka` kopiuje się sam. Atrybuty modelu: `Moc`, `Poziom`, `Procent`, `Czas`, `Odnowienie`. `Poziom` to tylko oznaczenie, siłę ustawia `Procent`.

## Do potwierdzenia (wybrał Claude)
- Które trzy moce, 15 s do powrotu, miejsce przy spawnie, brak sumowania.
