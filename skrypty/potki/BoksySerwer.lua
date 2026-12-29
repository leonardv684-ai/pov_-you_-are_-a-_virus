-- ServerScriptService.BoksySerwer (Script)
-- Boksy z potkami (arena do modelowania, poza cialem) to 2,3 mln trojkatow, wiecej niz cala reszta mapy.
-- W grze potrzebuje ich tylko serwer: skrypty leveli kopiuja z nich wzory potek od razu na starcie.
-- Potem boksy znikaja z mapy, wiec gracze ich nie wczytuja. W Studio (Edit) stoja jak zawsze.
local ServerStorage = game:GetService("ServerStorage")

local PO = 10 -- sekund od startu serwera: do tego czasu kazdy skrypt ma juz swoje kopie
local boksy = workspace:WaitForChild("Boksy z potkami", 30)
if not boksy then return end
task.wait(PO)
boksy.Parent = ServerStorage
