-- StarterPlayer.StarterPlayerScripts.UpuszczanieKlient (LocalScript)
-- Przycisk DROP: widac go, gdy gracz trzyma przedmiot. Klawisz G albo Backspace, na padzie strzalka w dol.
-- Sam przedmiot odklada na ziemie serwer: UpuszczanieSerwer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local gracz = Players.LocalPlayer
local zdarzenie = ReplicatedStorage:WaitForChild("UpuscPrzedmiot")

local gui = Instance.new("ScreenGui")
gui.Name = "UpuszczanieGui"
gui.ResetOnSpawn = false
gui.Parent = gracz:WaitForChild("PlayerGui")

local przycisk = Instance.new("TextButton")
przycisk.Name = "Drop"
przycisk.AnchorPoint = Vector2.new(1, 1)
przycisk.Size = UDim2.fromOffset(76, 76)
przycisk.BackgroundColor3 = Color3.fromRGB(215, 120, 30)
przycisk.Font = Enum.Font.FredokaOne
przycisk.TextColor3 = Color3.new(1, 1, 1)
przycisk.TextSize = 18
przycisk.Visible = false
przycisk.Parent = gui
local kolko = Instance.new("UICorner")
kolko.CornerRadius = UDim.new(0.5, 0)
kolko.Parent = przycisk
local obwodka = Instance.new("UIStroke")
obwodka.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
obwodka.Thickness = 4
obwodka.Color = Color3.fromRGB(255, 215, 140)
obwodka.Parent = przycisk

local napis = Instance.new("TextLabel")
napis.Name = "Wiadomosc"
napis.AnchorPoint = Vector2.new(0.5, 1)
napis.Position = UDim2.new(0.5, 0, 1, -110) -- nad ekwipunkiem
napis.Size = UDim2.fromOffset(400, 34)
napis.BackgroundTransparency = 1
napis.Font = Enum.Font.FredokaOne
napis.TextSize = 24
napis.TextColor3 = Color3.fromRGB(255, 225, 90)
napis.Visible = false
napis.Parent = gui
local obrys = Instance.new("UIStroke")
obrys.Thickness = 2
obrys.Parent = napis

local function ustawPrzycisk()
	local tryb = UserInputService.PreferredInput
	if tryb == Enum.PreferredInput.Touch then
		przycisk.Position = UDim2.new(1, -205, 1, -155) -- nad ATTACK
		przycisk.Text = "DROP"
	else
		przycisk.Position = UDim2.new(1, -150, 1, -154) -- na lewo od ATTACK
		przycisk.Text = if tryb == Enum.PreferredInput.Gamepad then "DROP\n[D-pad ↓]" else "DROP\n[G]"
	end
	przycisk.TextSize = if tryb == Enum.PreferredInput.Gamepad then 13 else 18
end
ustawPrzycisk()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(ustawPrzycisk)

local function trzyma()
	return gracz.Character and gracz.Character:FindFirstChildOfClass("Tool")
end
local function odswiez() przycisk.Visible = trzyma() ~= nil end
local function nowaPostac(postac)
	postac.ChildAdded:Connect(odswiez)
	postac.ChildRemoved:Connect(odswiez)
	odswiez()
end
gracz.CharacterAdded:Connect(nowaPostac)
if gracz.Character then nowaPostac(gracz.Character) end

local kontekst = Instance.new("InputContext")
kontekst.Name = "Upuszczanie"
local akcja = Instance.new("InputAction")
akcja.Name = "Drop"
akcja.Type = Enum.InputActionType.Bool
for _, klawisz in { Enum.KeyCode.G, Enum.KeyCode.Backspace, Enum.KeyCode.DPadDown } do
	local b = Instance.new("InputBinding")
	b.KeyCode = klawisz
	b.Parent = akcja
end
local dotyk = Instance.new("InputBinding")
dotyk.UIButton = przycisk
dotyk.Parent = akcja
akcja.Parent = kontekst
kontekst.Parent = ReplicatedStorage

-- pisanie na czacie nie moze upuszczac przedmiotow
local function pisze()
	if UserInputService:GetFocusedTextBox() then return true end
	local pasek = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return pasek ~= nil and pasek.IsFocused
end

akcja.Pressed:Connect(function()
	if trzyma() and not pisze() then zdarzenie:FireServer() end
end)

local numer = 0
zdarzenie.OnClientEvent:Connect(function(tekst)
	numer += 1
	local moj = numer
	napis.Text = tekst
	napis.Visible = true
	task.wait(1.8)
	if moj == numer then napis.Visible = false end
end)
