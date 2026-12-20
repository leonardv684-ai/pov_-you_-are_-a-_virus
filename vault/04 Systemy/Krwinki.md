---
tags: [system, aktualne]
---
# Krwinki

Przebudowa 20.12.2026: krwinki wyglądają jak prawdziwe i płyną przez całe naczynie z [[04 Krwiobieg]].

| Komórka | Wygląd | Co robi |
| --- | --- | --- |
| **Czerwona krwinka** | dysk wklęsły z obu stron (prawdziwy kształt) | płynie z krwią, omija gracza; ciemna bez tlenu, jasna z tlenem |
| **Płytka krwi** | mały kremowy odłamek | dotknięcie: **-5 HP** |
| **Limfocyt** | biała kula w guzkach | dotknięcie: **-10 HP** |
| **Biała krwinka (neutrofil)** | duża, półprzezroczysta, z fioletowym jądrem w płatach | patroluje tętnicę; dotknięcie: **-15 HP** i lekki odrzut |
| **Kolejka w kapilarze** | krwinki gęsiego, wygięte jak spadochron | w kapilarze oddają tlen i ciemnieją |
| **Tratwy** | wielkie krwinki na osoczu w zatoce | można po nich skakać |

## Technicznie
- Wzory: `ReplicatedStorage.KrwiobiegWzory` (krwinka, płytka, limfocyt, płatek zastawki, biała krwinka).
- Wszystko rysuje lokalnie `StarterPlayerScripts.KrwiobiegKlient`: 170 komórek (90 na telefonie), tylko do 170 studów od gracza.
- Krew płynie szybciej środkiem naczynia niż przy ścianie i przyspiesza z biciem serca (co 1,1 s).
- Obrażenia od małych białych komórek: klient zgłasza dotknięcie przez `KrwiobiegTrafienie`, serwer (`KrwiobiegSerwer`) sprawdza, czy gracz jest w naczyniu, i zabiera HP najwyżej raz na 0,8 s.
- Biała krwinka porusza się według czasu serwera, więc wszyscy widzą ją w tym samym miejscu, a serwer sam liczy trafienia.
- Kod w repo: `skrypty/krwiobieg/`.

## Stary system (usunięty)
Kostki 2×2×2 z `Workspace.Spawner` (8 na sekundę) i `KrwinkaGuard`. Kopia: `ServerStorage."Stary krwiobieg (kopia)"`.
