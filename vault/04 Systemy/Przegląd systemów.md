---
tags: [system]
---
# Przegląd systemów

Miejsce „ludzkie ciało”, stan z 20.12.2026.

| Skrypt | Gdzie | Co robi |
| --- | --- | --- |
| `KamienSerwer`, `KamienKlient`, `SkrobakKlient` | serwer, klient, narzędzie | hak dentystyczny i zdrapywanie kamienia ([[Kamień nazębny]]) |
| `SwordService` | ServerScriptService | miecz: zamach, trafienia, obrażenia |
| `VirusController` | ServerScriptService | ruch i atak wirusów z tagiem `Virus` ([[Wrogowie]]) |
| `WykalaczkaSerwer` | ServerScriptService | wykałaczka po walce w nosie i po wirusie lvl 2 ([[Narzędzia]]) |
| `NosWalkaSerwer`, `NosWalkaKlient`, `NosWalkaDane` | serwer, klient, moduł | fazy w nosie i plucie w całej grze ([[Walka w nosie]]) |
| `SkrobakBakterieSerwer`, `BakterieRuch` | ServerScriptService | bakterie przeszkadzające w szukaniu haka ([[Bakterie w ustach]]) |
| `JezykSerwer`, `JezykKlient`, `JezykRuch` | serwer, klient, moduł | ruch języka ([[Język]]) |
| `KrwiobiegSerwer`, `KrwiobiegKlient`, `KrwiobiegDane` | serwer, klient, moduł | naczynie, krwinki, zastawki, tratwy, białe krwinki ([[04 Krwiobieg]], [[Krwinki]]) |
| `leaderstats`, `zapisywanie`, `TeethData` | serwer | licznik i zapis zębów ([[Zęby i sklep]]) |
| `PotkiSerwer`, `PotkiKlient`, `PotkiAnimacja` | serwer, klient, moduł klienta | podnoszenie i moce potek, animacja picia, licznik ([[Potki]]) |
| `UpuszczanieSerwer`, `UpuszczanieKlient` | serwer, klient | upuszczanie i ponowne podnoszenie przedmiotów ([[Upuszczanie przedmiotów]]) |
| `PlucaSerwer`, `PlucaKlient`, `PlucaDane` | serwer, klient, moduł | level w płucach ([[Level w płucach]]) |
| `ObszaryKlient` | StarterPlayerScripts | napisy przy wejściu do nowego obszaru ([[Napisy obszarów]]) |
| `BrzuchSerwer`, `BrzuchKlient`, `BrzuchDane` | serwer, klient, moduł | level w brzuchu ([[Level w brzuchu]]) |
| `BrzuchMuzyka` | StarterPlayerScripts | muzyka w brzuchu ([[06 Żołądek]]) |
| `JelitaDane` | moduł | pokoje jelit ([[15 Jelita]]) |
| `JelitaMuzyka` | StarterPlayerScripts | muzyka w jelitach ([[15 Jelita]]) |
| `UstaMuzyka` | StarterPlayerScripts | muzyka w ustach ([[01 Usta]]) |
| `TeleportSerwer`, `TeleportKlient` | ServerScriptService | teleport i pomijanie leveli, tylko dla twórcy gry ([[Teleport do leveli]]) |
| `player collision` | ServerScriptService | gracze w grupie kolizji `players` |
| `AdminPanel` | ServerScriptService | gotowy panel admina, klawisz F2 ([[Panel admina]]) |
| `low 67 puca` | Workspace | strefa niskiej grawitacji ([[03 Płuca]]) |
| `StarterCharacter` | StarterPlayer | model gracza ([[Postać wirusa]]) |
| `IAV_Level04_*` | kilka miejsc | [[Poziom 04 Krwiobieg]] |

`ServerStorage.BlockLuaScripts` to dane wtyczki do kodowania blokami. Nie ruszać ręcznie.
W Workspace leży też darmowy model `Rainbow Star Periastron`.

## Wydajność (zmierzone 23.12.2026)
- `low 67 puca` sprawdza same pozycje graczy. Wcześniej 10 razy na sekundę przeszukiwała 729 części, za każdym razem 4–5 ms serwera, nawet gdy nikogo w niej nie było.
- `PotkiKlient` pamięta ruchome części potek i przesuwa je jednym `BulkMoveTo`: 8 potek 0,46 → 0,20 ms na klatkę, wygląd ten sam.
- Panel admina zajmował tylko 0,05 ms na klatkę. Jego pętla działa teraz tylko przy włączonym Fly albo Noclip.
- Zasada: nie używać w pętli `GetPartsInPart` na dużej strefie, gdy wystarczy sprawdzić pozycje graczy.
- Skrypt strefy i skrypty lobby są tylko w Studio.
