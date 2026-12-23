---
tags: [region]
numer: 02
id: Nose
typ: główna
status: zbudowany, czeka na test
---
# 02 Nos

**Skąd:** [[01 Usta]]
**Dokąd:** [[01 Usta]] (zjazd na język, tylko w jedną stronę), odnogi: [[11 Oczy]], [[12 Ucho wewnętrzne]]
**Wysokość podłogi w planie AI:** Y = 893 (stopy = 0, czubek głowy ≈ 1000)

## Co było w planie AI
- Dwa kanały nosowe i półka prowadząca w stronę oczu.
- **Wnęka z mieczem** wbitym w boczną ścianę.
- Jednokierunkowa zjeżdżalnia z powrotem na język.

## Stan w naszej grze
Od 21.12.2026 **wnętrze** nosa ma budowę z obrazka anatomicznego od użytkownika. Z zewnątrz jest goła bryła, bo gracz jej nie widzi.

![[nos-wnetrze.jpg]]

Komora ma ok. 190 studów wysokości (powiększona o 30% 21.12.2026): szeroka na dole, zwęża się ku nasadzie. Czubek nosa jest po stronie zachodniej (X = -256), tył po wschodniej (X = -112). Obie ściany boczne są swoim lustrem. Wszystko leży w `Workspace.Nos`:

| Element | Co to jest na obrazku |
| --- | --- |
| `kosc nosowa` | nasal bone, jasnofioletowa, na górze |
| `chrzastka gorna` | upper lateral cartilage, jasnoniebieska |
| `chrzastka skrzydlowa` | lateral crus, duża niebieska wypukłość |
| `trzeszczki` | sesamoid cartilage, 7 żółtych kulek na ścianę |
| `chrzastki dodatkowe` | accessory cartilage, 3 czerwone na ścianę |
| `tkanka`, `Kulki tkanki` | fibro-areolar tissue, kremowa z [[Kulki\|kulkami]] |
| `slupek nosa` | columella, medial crus i kolec nosowy na środku podłogi |
| `podloga` | podłoga (Y = 24,4) z dwoma nozdrzami w kształcie płytkich mis |
| `sciany` | 218 płatów [[Ściana w nosie]], wypukłą stroną do środka |
| `skorupa` | bloki za ścianami, zamykają szczeliny |
| `naczynie wylot` | dach nad końcem rury i kołnierz wokół wylotu |
| `swiatlo` | 6 świateł |
| `przejscia` | równe drogi pod przyszły level, opis niżej |
| `wejscia` | 14 wejść do komór, opis niżej |

- Kształt (profile i obrysy w pikselach obrazka) jest w `ServerStorage.NosKsztalt`. Służy tylko do budowania.
- Stary nos: `ServerStorage."Stary nos (kopia)"` (45 części, atrybut `StaryRodzic` mówi, skąd są). Można usunąć, gdy nowy się przyjmie.
- Zielony wirus lvl 2 stoi teraz daleko poza nosem. Walkę w nosie robią nowe wirusy: [[Walka w nosie]].
- Sprawdzone promieniami w Studio: nos szczelny, wylot rury wolny, podłoga wszędzie.
- **Położenie nosa:** `Nos:GetPivot()` ma być ok. (-173,4; 108,1; 283,0). 23.12.2026 cały model był przesunięty o (55; 22; -42), nie wiadomo jak, i ściany nosa zatkały wylot rury. Odstawiony według `ServerStorage."Nos przed wejsciami (kopia)"`. Gdy nie da się wejść do nosa, najpierw sprawdź to.

### Przejścia pod level
Użytkownik chce zrobić z nosa level, więc drogi są równe i bez schodków:
- **`podest`**: płaska platforma przy wylocie rury (Y = 51,5). Gracz nie spada już od razu na podłogę.
- **`droga na gore`**: ok. 425 studów wzdłuż ścian, półtora okrążenia. Na zmianę płaskie odcinki (28 studów) i łagodne podejścia (12 studów w górę).
- **`meta`**: szeroka płaska platforma na Y = 112, pod kością nosową.
- **`droga na dol`**: jeden zjazd z podestu na podłogę przy czubku nosa.
- Na podłodze w słupku nosa jest przerwa na przejście między stronami.

Drogi są szerokie na ok. 11 studów. Buduje je `ServerStorage.NosPrzejscia`: tam zmienia się szerokość i wysokość mety. Niewidzialne zapory nosa (`Krwiobieg.Zapory`) są przesunięte: północ Z = 406, góra Y = 226, w zachodniej jest okno na komorę czubka.

### Wejścia do komór
Użytkownik chce wielu wejść, żeby zrobić z nosa level. Jest ich 14, każde przy innej części z obrazka. Wejście to okrągły otwór z wieńcem z [[Kulki|kulek]], krótka rurka i pusta okrągła komora z płaską podłogą (ok. 27 studów szerokości).

| Gdzie | Wejścia |
| --- | --- |
| Podłoga nosa | 1 tył południe, 2 kolec nosowy, 3 chrząstka dodatkowa dolna, 4 tkanka tylna, 5 tkanka środkowa, 6 tkanka przednia (przy brzegu nozdrza) |
| Droga na górę | 7 tył nosa, 8 chrząstka skrzydłowa, 9 czubek nosa, 10 chrząstka górna południe, 11 trzeszczki |
| Meta (Y = 112) | 12 chrząstka górna północ, 13 grzbiet północ, 14 grzbiet południe |

- Wszystko leży w `Workspace.Nos.wejscia`, po jednym modelu na wejście. Atrybuty `Srodek` (środek podłogi komory) i `Wejscie` (punkt przed otworem) przydadzą się w skryptach levelu.
- Z komór wychodzą wrogowie: [[Walka w nosie]].
- Nos sprzed wycięcia otworów: `ServerStorage."Nos przed wejsciami (kopia)"`.
- **Uwaga:** ponowne uruchomienie `NosPrzejscia` buduje tylko drogi, wejść nie rusza.

### Wejście do oczu
Na mecie (Y = 112), na środku zachodniej ściany, między wejściami 13 i 14. Zamyka je [[Kamień nazębny]] z ust, ale trzeba **Dental Scraper poziomu 2**. Skrobak ulepsza się po rozpuszczeniu gumy w brzuchu. Za kamieniem jest komora i tunel do oczu: [[11 Oczy]].

- `Workspace.KamienOczy`: kamień (kopia tego z ust, 1,15×), atrybut `Poziom` = 2.
- `Workspace.Nos."Wejscie do oczu"`: tunel i komora za kamieniem, stąd idzie się do [[11 Oczy]]. Nie leży w `wejscia`, więc bakterie z niej nie wychodzą.
- 8 części ściany sprzed wycięcia: `ServerStorage."Nos przed wejsciem do oczu (kopia)"`.

### Do sprawdzenia w grze
- [ ] Wejście do oczu: napis i odbijanie skrobaka poziomu 1
- [ ] Wyjście z rury na podest i obie drogi: na górę i na dół
- [ ] Czy da się wyjść z nozdrzy
- [ ] [[Walka w nosie]]
- [ ] Światło po wyjściu z naczynia
- [ ] Wejście do każdej z 14 komór i powrót
- [ ] Płynność na telefonie (ok. 246 tys. trójkątów razem z komorami)

## Nasze pomysły
- _(dopisujemy tutaj)_

Powiązane: [[Mapa ciała]] · [[Ściana w nosie]] · [[Kulki]] · [[Tekstura ciała]]
