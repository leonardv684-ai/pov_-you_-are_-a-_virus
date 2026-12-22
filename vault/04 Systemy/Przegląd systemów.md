---
tags: [system]
---
# Przegląd systemów

Miejsce „ludzkie ciało”, stan z 20.12.2026.

| Skrypt | Gdzie | Co robi |
| --- | --- | --- |
| `Hammerspawner` | ServerScriptService | losuje miejsce młotka ([[Narzędzia]]) |
| `SwordService` | ServerScriptService | miecz: zamach, trafienia, obrażenia |
| `VirusController` | ServerScriptService | ruch i atak wirusów z tagiem `Virus` ([[Wrogowie]]) |
| `WykalaczkaSerwer` | ServerScriptService | wykałaczka po walce w nosie i po wirusie lvl 2 ([[Narzędzia]]) |
| `NosWalkaSerwer`, `NosWalkaKlient`, `NosWalkaDane` | serwer, klient, moduł | fazy w nosie i plucie w całej grze ([[Walka w nosie]]) |
| `MlotekBakterieSerwer`, `BakterieRuch` | ServerScriptService | bakterie przeszkadzające w szukaniu młotka ([[Bakterie w ustach]]) |
| `JezykSerwer`, `JezykKlient`, `JezykRuch` | serwer, klient, moduł | ruch języka ([[Język]]) |
| `KrwiobiegSerwer`, `KrwiobiegKlient`, `KrwiobiegDane` | serwer, klient, moduł | naczynie, krwinki, zastawki, tratwy, białe krwinki ([[04 Krwiobieg]], [[Krwinki]]) |
| `leaderstats`, `zapisywanie`, `TeethData` | serwer | licznik i zapis zębów ([[Zęby i sklep]]) |
| `DeskaService`, `DeskaEfekty` | serwer, klient | rozbijanie desek i drzazgi ([[Narzędzia]]) |
| `PotkiSerwer`, `PotkiKlient`, `PotkiAnimacja` | serwer, klient, moduł klienta | podnoszenie i moce potek, animacja picia, licznik ([[Potki]]) |
| `UpuszczanieSerwer`, `UpuszczanieKlient` | serwer, klient | upuszczanie i ponowne podnoszenie przedmiotów ([[Upuszczanie przedmiotów]]) |
| `PlucaSerwer`, `PlucaKlient`, `PlucaDane` | serwer, klient, moduł | level w płucach ([[Level w płucach]]) |
| `ObszaryKlient` | StarterPlayerScripts | napisy przy wejściu do nowego obszaru ([[Napisy obszarów]]) |
| `TeleportSerwer`, `TeleportKlient` | ServerScriptService | teleport i pomijanie leveli, tylko dla twórcy gry ([[Teleport do leveli]]) |
| `player collision` | ServerScriptService | gracze w grupie kolizji `players` |
| `AdminPanel` | ServerScriptService | gotowy panel admina, klawisz F2 |
| `low 67 puca` | Workspace | strefa niskiej grawitacji ([[03 Płuca]]) |
| `StarterCharacter` | StarterPlayer | model gracza ([[Postać wirusa]]) |
| `IAV_Level04_*` | kilka miejsc | [[Poziom 04 Krwiobieg]] |

`ServerStorage.BlockLuaScripts` to dane wtyczki do kodowania blokami. Nie ruszać ręcznie.
W Workspace leży też darmowy model `Rainbow Star Periastron`.
