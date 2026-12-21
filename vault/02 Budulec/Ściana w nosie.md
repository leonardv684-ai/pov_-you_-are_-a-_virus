---
tags: [budulec, aktualne]
---
# Ściana w nosie

Podstawowy element ścian. Wygięty pionowy płat; postawione obok siebie dają pofałdowaną tkankę.

![[nos-sciany.jpg]]

| Cecha | Wartość |
| --- | --- |
| Nazwa w Studio | `Sciana w nosie` |
| Miejsce | `Workspace.Nos.sciany`, stare płaty w `ServerStorage."Stary nos (kopia)"` |
| Typ | UnionOperation |
| Liczba | 218 |
| Rozmiar wzorca | 11,77 × 6,53 × 44,01; w nowym nosie płaty są spłaszczone do 3,2 i zwężają się ku górze |
| Materiał | SmoothPlastic, przyczepność 2 |
| Tekstura | [[Tekstura ciała]] jako materiał `Sciana naczynia` |
| Fizyka | zakotwiczona, koliduje |

## Jak stawiamy łuk
- Kolejne płaty w łuku są obrócone względem siebie o **11°**.
- Wysokość ściany zmieniamy **długością Z**, a przekroju nie ruszamy.
- Nowa komora nosa: X od -238 do -113, Y od 31 do 178, Z od 247 do 333.
- W nowym nosie płaty stoją wypukłą stroną do środka, bo ostre krawędzie wystawały jak kolce.

## Rodzina elementów
- `Zjezdzalnia zyly`: ten sam przekrój jako rynna (18 szt. w `Sciany`) i jako połówki rury naczynia w `Workspace.Krwiobieg`, zobacz [[04 Krwiobieg]].
- `przejscie do gardla` (10 szt.)
- `Podloga w nosie` (1 szt., w `Workspace.Nos.podloga`)
- `InnerBody` (77 szt.): proste płyty z tą samą teksturą, ściany w ustach.

## Na co uważać
- Między płatami bywają szczeliny. W nosie zamyka je `skorupa` za ścianą.
