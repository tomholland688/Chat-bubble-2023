if not game:IsLoaded() then
	game.Loaded:Wait()
end

-- Bersihkan script lama jika dijalankan ulang di Delta
if getgenv and getgenv().Old2023ChatCleanup then
	pcall(getgenv().Old2023ChatCleanup)
end

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local Chat = game:GetService("Chat")
local TextChatService = game:GetService("TextChatService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local connections = {}

-- 1. Matikan bubble chat bawaan Roblox
local function disableDefaultBubbleChat()
	pcall(function()
		Chat.BubbleChatEnabled = false
	end)

	pcall(function()
		local bubbleConfig = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
		if bubbleConfig then
			bubbleConfig.Enabled = false
		end
	end)

	pcall(function()
		local expChat = CoreGui:FindFirstChild("ExperienceChat")
		if expChat then
			local bubbleContainer = expChat:FindFirstChild("bubbleChat", true)
			if bubbleContainer then
				bubbleContainer.Visible = false
			end
			for _, obj in ipairs(expChat:GetDescendants()) do
				if obj:IsA("BillboardGui") then
					obj.Enabled = false
				end
			end
		end
	end)
end

disableDefaultBubbleChat()

pcall(function()
	local expChat = CoreGui:FindFirstChild("ExperienceChat")
	if expChat then
		table.insert(connections, expChat.DescendantAdded:Connect(function(obj)
			if obj.Name == "bubbleChat" and obj:IsA("GuiObject") then
				obj.Visible = false
			elseif obj:IsA("BillboardGui") then
				obj.Enabled = false
			end
		end))
	end
end)

-- 2. Pengaturan tampilan Bubble Chat 2023 (lebih kecil & celah pas)
local BUBBLE_COLOR = Color3.fromRGB(255, 255, 255)
local TEXT_COLOR = Color3.fromRGB(57, 59, 61)
local FONT = Enum.Font.Gotham
local TEXT_SIZE = 18
local MIN_WIDTH = 40
local MAX_WIDTH = 220
local PADDING_X = 22
local PADDING_Y = 12
local BUBBLE_LIFETIME = 10
local MAX_BUBBLES = 3

local function getOrCreateChatBillboard(character)
	if not character then return nil end
	local head = character:FindFirstChild("Head")
	if not head then return nil end

	local existing = head:FindFirstChild("Old2023BubbleChat")
	if existing then
		return existing
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Old2023BubbleChat"
	billboard.Adornee = head
	billboard.Size = UDim2.fromOffset(280, 320)
	billboard.StudsOffset = Vector3.new(0, 0, 0)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
	billboard.MaxDistance = 65
	billboard.AlwaysOnTop = false
	billboard.ClipsDescendants = false
	billboard.Parent = head

	local container = Instance.new("Frame")
	container.Name = "Container"
	container.Size = UDim2.new(1, 0, 0.5, 0)
	container.Position = UDim2.new(0, 0, 0, 0)
	container.BackgroundTransparency = 1
	container.Parent = billboard

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 10)
	layout.Parent = container

	return billboard
end

local function createBubble(player, messageText)
	local character = player.Character
	if not character then return end

	local billboard = getOrCreateChatBillboard(character)
	if not billboard then return end

	local container = billboard:FindFirstChild("Container")
	if not container then return end

	local currentBubbles = {}
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Frame") then
			table.insert(currentBubbles, child)
		end
	end
	if #currentBubbles >= MAX_BUBBLES then
		table.sort(currentBubbles, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		currentBubbles[1]:Destroy()
	end

	local textBounds = TextService:GetTextSize(
		messageText,
		TEXT_SIZE,
		FONT,
		Vector2.new(MAX_WIDTH - PADDING_X, 500)
	)

	local bubbleWidth = math.max(MIN_WIDTH, textBounds.X + PADDING_X)
	local bubbleHeight = textBounds.Y + PADDING_Y

	local wrapper = Instance.new("Frame")
	wrapper.Name = "BubbleWrapper"
	wrapper.Size = UDim2.fromOffset(bubbleWidth, bubbleHeight + 9)
	wrapper.BackgroundTransparency = 1
	wrapper.LayoutOrder = os.clock() * 1000
	wrapper.Parent = container

	local bubble = Instance.new("Frame")
	bubble.Name = "Bubble"
	bubble.AnchorPoint = Vector2.new(0.5, 0)
	bubble.Position = UDim2.new(0.5, 0, 0, 0)
	bubble.Size = UDim2.fromOffset(bubbleWidth, bubbleHeight)
	bubble.BackgroundColor3 = BUBBLE_COLOR
	bubble.BackgroundTransparency = 0.03
	bubble.BorderSizePixel = 0
	bubble.ZIndex = 2
	bubble.Parent = wrapper

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = bubble

	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.Size = UDim2.fromOffset(14, 14)
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 0, bubbleHeight - 2)
	tail.Rotation = 45
	tail.BackgroundColor3 = BUBBLE_COLOR
	tail.BackgroundTransparency = 0.03
	tail.BorderSizePixel = 0
	tail.ZIndex = 1
	tail.Parent = wrapper

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 1, -8)
	label.Position = UDim2.fromOffset(8, 4)
	label.BackgroundTransparency = 1
	label.Text = messageText
	label.TextColor3 = TEXT_COLOR
	label.Font = FONT
	label.TextSize = TEXT_SIZE
	label.TextWrapped = true
	label.ZIndex = 3
	label.Parent = bubble

	-- Animasi muncul
	bubble.Size = UDim2.fromOffset(bubbleWidth * 0.85, bubbleHeight * 0.85)
	TweenService:Create(
		bubble,
		TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromOffset(bubbleWidth, bubbleHeight) }
	):Play()

	-- Hilang otomatis
	task.delay(BUBBLE_LIFETIME, function()
		if not wrapper.Parent then return end
		local fadeInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(bubble, fadeInfo, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(tail, fadeInfo, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(label, fadeInfo, { TextTransparency = 1 }):Play()
		task.wait(0.32)
		if wrapper.Parent then
			wrapper:Destroy()
		end
	end)
end

-- 3. Tangkap pesan chat
if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
	table.insert(connections, TextChatService.MessageReceived:Connect(function(textChatMessage)
		if textChatMessage.Status ~= Enum.TextChatMessageStatus.Success then return end
		local textSource = textChatMessage.TextSource
		if not textSource then return end

		local player = Players:GetPlayerByUserId(textSource.UserId)
		if player and textChatMessage.Text ~= "" then
			createBubble(player, textChatMessage.Text)
		end
	end))
else
	local function hookPlayer(player)
		table.insert(connections, player.Chatted:Connect(function(msg)
			if msg ~= "" then
				createBubble(player, msg)
			end
		end))
	end

	for _, player in ipairs(Players:GetPlayers()) do
		hookPlayer(player)
	end
	table.insert(connections, Players.PlayerAdded:Connect(hookPlayer))
end

-- Simpan fungsi pembersih
if getgenv then
	getgenv().Old2023ChatCleanup = function()
		for _, conn in ipairs(connections) do
			pcall(function() conn:Disconnect() end)
		end
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character and player.Character:FindFirstChild("Head") then
				local old = player.Character.Head:FindFirstChild("Old2023BubbleChat")
				if old then old:Destroy() end
			end
		end
	end
end
