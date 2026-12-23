---
tags: [system]
---
# Panel admina

Gotowy panel w miejscu „ludzkie ciało”: `ServerScriptService.AdminPanel`. Otwiera się klawiszem F2 albo przyciskiem na górnym pasku. W lobby go nie ma (sprawdzone 23.12.2026).

## Z czego się składa

| Element | Typ | Co robi |
| --- | --- | --- |
| `AdminService` | Script | uprawnienia, akcje, bany, role, wydarzenia |
| `Config` | ModuleScript | ustawienia |
| `AdminPanelClient` | LocalScript | okno panelu |
| `AnnouncementClient` | LocalScript | ogłoszenia, pogoda, efekty, FPS i ping |
| `Tools` | Folder | pusty |

## Kopia sprzed zmian
Kopia z 23.12.2026 leży w `skrypty/admin-panel/`. Wszystkie 4 skrypty zgadzają się z oryginałem ze Studia co do bajta.

**Jak cofnąć zmiany:** wkleić treść plików z kopii do skryptów o tych samych nazwach w `ServerScriptService.AdminPanel`. Jeśli pliki w repo zostały już zmienione, wziąć je z commita „Panel admina: kopia przed zmianami”.

Kopia nie obejmuje danych zapisanych na serwerach Robloxa: banów, nadanych ról i wyglądu panelu (`AdminPanelBans_v1`, `AdminPanelRoles_v1`, `AdminPanelPrefs_v1`).
