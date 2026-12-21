---
tags: [region]
numer: 03
id: Lungs
typ: główna
status: zaczęty
---
# 03 Płuca

**Skąd:** [[01 Usta]] (gardło)
**Dokąd:** [[04 Krwiobieg]]
**Wysokość podłogi w planie AI:** Y = 665 (stopy = 0, czubek głowy ≈ 1000)

## Co było w planie AI
- Tchawica z pierścieniami, rozwidlenie i oskrzela.
- Dwie pętle po cztery puste komory (prawe 1-4, lewe 1-4).
- Lewa komora 1 = **test wiatru**: po 1 s podmuch unosi gracza, grawitacja mniejsza o 40%.

## Stan w naszej grze
**Wnętrze** płuc wygląda jak model anatomiczny ze zdjęcia (20.12.2026). Z zewnątrz są gołe bryły, bo gracz ich nie widzi.

![[pluca-wnetrze.jpg]]

Wszystko leży w `Workspace.Pluca`:

| Element | Co to jest |
| --- | --- |
| `puco 1`, `puco 2` | puste bryły z [[Tekstura ciała\|teksturą ciała]], muszą mieć włączone `CanCollide` |
| `puco 1 wnetrze`, `puco 2 wnetrze` | `siatka` na ścianach, `gabka` i `obwodka` na płaskiej ścianie przy wejściu (bez kolizji) |
| `oskrzela`, `zyly`, `tetnice` | rury na ścianach, można po nich skakać |
| `Kulka` | 14 [[Kulki\|kulek]] w każdym płucu, w modelach `pokoje` |
| `swiatlo` | 5 świateł w każdym płucu, po jednym na pokój |
| `pierscienie w rurach` | pierścienie wewnątrz zjeżdżalni z gardła, bez kolizji |

- Strefa `low 67 puca` z niską grawitacją: grawitacja 20 zamiast 196,2 i skok na 35 studów.
- Strefa kończy się od góry na wysokości -86, czyli na szczycie płuc (21.12.2026, wcześniej -25). Rury z gardła mają zwykłą grawitację i zwykły skok.
- Siła strefy dopasowuje się na bieżąco do masy gracza. Wcześniej liczyła się raz, razem z młotkiem, i po jego schowaniu lub zużyciu wystrzeliwała gracza w górę jak armata.
- Strefa łapie gracza dopiero, gdy jego środek jest w niej przez ok. 0,4 s. Wcześniej łapała go tuż po odrodzeniu i pierwszy skok miał do 35 studów.
- Stare płuca: `ServerStorage.Stare pluca (kopia)`. Można usunąć, gdy nowe się przyjmą.
- Unie mają około 74 tys. trójkątów.

### Pokoje (21.12.2026)
Każde płuco jest podzielone na 5 połączonych pomieszczeń. Drugie płuco to lustro pierwszego.

![[pluca-pokoje.jpg]]

| Pokój | Co w nim jest | Dokąd dalej |
| --- | --- | --- |
| 1. Góra: hol | wlot z gardła, białe oskrzela | otwór w podłodze do 2 |
| 2. Środek, lewy: tętnice | czerwone słupy i pozioma rura | okrągłe drzwi do 3, otwór w dół do 5 |
| 3. Środek, prawy: żyły | niebieskie słupy i pozioma rura | otwór w dół do 4 |
| 4. Dół, prawy: oskrzeliki | białe rury z pierścieniami | okrągłe drzwi do 5 |
| 5. Dół, lewy: pęcherzyki | grono 10 [[Kulki\|kulek]] | otwór w suficie, skok z powrotem do 2 |

- Leży w `Workspace.Pluca`, w `puco 1 pokoje` i `puco 2 pokoje`. `podloga ...` i `sciana ...` to sam wygląd, chodzi się po częściach `kolizja` schowanych w środku.
- Otwory mają średnicę 13–17 studów. Sprawdzone promieniami w Studio: wszystkie wolne, podłogi bez dziur.
- W płucu jest teraz 14 kulek zamiast 7 i 5 świateł zamiast 2.
- Wersja bez pokoi: `ServerStorage."Pluca bez pokoi (kopia)"`.

### Do sprawdzenia w grze
- [ ] Wejście do rur i płuc z młotkiem i schowanie go: gracz nie może lecieć w górę
- [ ] Czy da się wrócić z płuc rurą do ust, skoro w rurze jest teraz zwykły skok
- [ ] Czy gracz stoi w obu płucach i nie wypada (kolizja włączona po ostatnim nieudanym teście)
- [ ] Wejście z obu zjeżdżalni
- [ ] Skakanie po naczyniach
- [ ] Przejście przez wszystkie 5 pokoi i skok z dołu z powrotem na górę
- [ ] Płynność na telefonie

## Nasze pomysły
- _(dopisujemy tutaj)_

## Propozycje Claude'a (21.12.2026)

**Wybrane i zbudowane 21.12.2026, czeka na ocenę po teście: [[Level w płucach]].** Poniżej zostaje pierwotna propozycja.
Obejrzane w Studio od środka, bez testu gry. Każde płuco to jedna wysoka komora (ok. 65 × 56 studów, 116 wysokości), wlot z gardła jest u góry. Nie widać zadania, wrogów ani wyjścia.

**Rdzeń: „Make them cough”.** Gracz spada na dno, zakaża płuco, a kaszel wyrzuca go na zewnątrz.
1. **Oddech:** wdech ciągnie w dół, wydech unosi. Skok na wydechu niesie wyżej. Ściany jaśnieją przy wydechu, żeby było widać rytm.
2. **Zakażanie pęcherzyków:** 7 kulek w płucu to cele. Przytrzymanie przy kulce ją zakaża, kulka zmienia kolor.
3. **Kaszel:** po zakażeniu wszystkich kulek całe płuco się trzęsie i podmuch wystrzeliwuje graczy górą.

**Dodatki:**
- **Makrofag:** wielki, powolny strażnik na dnie, zjada wirusa, który za długo stoi. Ucieka się w górę po rurach.
- **Śluz:** lepkie plamy na ścianach, spowalniają, ale można się na nich zatrzymać podczas wdechu.
- **Dwa płuca, dwie drużyny:** gracze dzielą się na lewe i prawe, kaszel rusza dopiero, gdy oba są zakażone. Solo wystarczy jedno.
- **Płuco palacza:** jedno z płuc ciemne, ze smołą zamiast śluzu i mgłą. Trudniejsze, więcej zębów.
- **Tlenowa winda:** krwinki płyną wzdłuż rur, można się ich złapać i podjechać.

**Do ustalenia:** dokąd prowadzi wyjście. Notatka mówi o krwiobiegu, ale obecny krwiobieg łączy usta z nosem.

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
