---
tags: [system]
---
# Panel admina

Gotowy panel w miejscu „ludzkie ciało”: `ServerScriptService.AdminPanel`. Otwiera się klawiszem F2 albo przyciskiem na górnym pasku. W lobby go nie ma (sprawdzone 23.12.2026).

## Z czego się składa

| Element | Typ | Co robi |
| --- | --- | --- |
| `AdminService` | Script | uprawnienia, akcje, bany, role, wydarzenia (okno używa tylko `selfinvisible` i `flyshift`) |
| `Config` | ModuleScript | ustawienia |
| `AdminPanelClient` | LocalScript | ikonka i okno panelu, od 23.12.2026 tylko trzy przełączniki |
| `AnnouncementClient` | LocalScript | ogłoszenia, pogoda, efekty, FPS i ping |
| `Tools` | Folder | pusty |

## Stan na 23.12.2026
Wszystkie stare strony i opcje są usunięte. Działa ikonka na górnym pasku, klawisz F2, krzyżyk i przesuwanie okna. Nowe rzeczy wstawiamy w ramkę `Content` w `AdminPanelClient`.

Nadal działają rzeczy spoza okna: licznik FPS i ping, podpisy ról nad głowami i sprawdzanie banów przy wejściu.

## Przełączniki (prawy dolny róg okna)
Każdy ma z boku ON albo OFF. Klika się w dowolne miejsce wiersza: nazwę, tło albo samo ON/OFF. Nie mają klawiszy do włączania (decyzja na razie). Czeka na test.

- **Fly:** WSAD leci tam, gdzie patrzy kamera, spacja w górę, Shift w dół, 60 studów na sekundę (`FLY_SPEED`). Na telefonie i padzie działa drążek, a w górę leci się, patrząc w górę. Na czas lotu serwer wyłącza Shift Lock (`flyshift` w `AdminService`), żeby Shift nie blokował kamery. LocalScript nie może tego zmienić, bo zgłasza błąd. Ściany zatrzymują.
- **Noclip:** gracz przechodzi przez ściany. Z Fly daje latanie przez ściany.
- **Invisibility:** inni gracze nie widzą wirusa, narzędzia w ręce, nazwy ani podpisu roli. Admin też siebie nie widzi. Robi to serwer (`selfinvisible` w `AdminService`). Wrogowie dalej atakują, a światło wirusa zostaje.

Śmierć wyłącza wszystkie trzy. Fly nie włączy się, gdy gracza niesie wiatr w płucach albo działa osobny przycisk FLY: [[Teleport do leveli]].

## Kopia sprzed zmian
Pełna wersja z 23.12.2026 jest w commicie `4f533c1` („Panel admina: kopia przed zmianami”), folder `skrypty/admin-panel/`. Wszystkie 4 skrypty zgadzały się wtedy z oryginałem ze Studia co do bajta. W samym folderze leży teraz obecna wersja.

**Jak cofnąć zmiany:** wziąć pliki z commita `4f533c1` i wkleić ich treść do skryptów o tych samych nazwach w `ServerScriptService.AdminPanel`.

Kopia nie obejmuje danych zapisanych na serwerach Robloxa: banów, nadanych ról i wyglądu panelu (`AdminPanelBans_v1`, `AdminPanelRoles_v1`, `AdminPanelPrefs_v1`).
