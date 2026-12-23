---
tags: [system]
---
# Panel admina

Gotowy panel w miejscu „ludzkie ciało”: `ServerScriptService.AdminPanel`. Otwiera się klawiszem F2 albo przyciskiem na górnym pasku. W lobby go nie ma (sprawdzone 23.12.2026).

## Z czego się składa

| Element | Typ | Co robi |
| --- | --- | --- |
| `AdminService` | Script | uprawnienia, akcje, bany, role, wydarzenia (bez zmian, okno już ich nie używa) |
| `Config` | ModuleScript | ustawienia |
| `AdminPanelClient` | LocalScript | ikonka i okno panelu, od 23.12.2026 puste |
| `AnnouncementClient` | LocalScript | ogłoszenia, pogoda, efekty, FPS i ping |
| `Tools` | Folder | pusty |

## Stan na 23.12.2026
Okno jest puste: został nagłówek z tytułem i krzyżyk. Działa ikonka na górnym pasku, klawisz F2 i przesuwanie okna. Wszystkie strony i opcje są usunięte. Nowe rzeczy wstawiamy w ramkę `Content` w `AdminPanelClient`. Czeka na test.

Nadal działają rzeczy spoza okna: licznik FPS i ping, podpisy ról nad głowami i sprawdzanie banów przy wejściu.

## Kopia sprzed zmian
Pełna wersja z 23.12.2026 jest w commicie `4f533c1` („Panel admina: kopia przed zmianami”), folder `skrypty/admin-panel/`. Wszystkie 4 skrypty zgadzały się wtedy z oryginałem ze Studia co do bajta. W samym folderze leży teraz obecna, pusta wersja.

**Jak cofnąć zmiany:** wziąć pliki z commita `4f533c1` i wkleić ich treść do skryptów o tych samych nazwach w `ServerScriptService.AdminPanel`.

Kopia nie obejmuje danych zapisanych na serwerach Robloxa: banów, nadanych ról i wyglądu panelu (`AdminPanelBans_v1`, `AdminPanelRoles_v1`, `AdminPanelPrefs_v1`).
