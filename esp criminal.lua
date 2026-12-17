
--==================================================
-- OPTIMIZED LOOT VALUE ESP + 2 INDEPENDENT SEARCHES + NPC ESP
-- Loot ESP + NPC ESP
-- Cached loot values/names
-- Event-based loot and NPC detection
-- MIN/MAX: $0 - $60,000, step $500
-- Either name search bypasses value filter
--==================================================

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local LootFolder = workspace:WaitForChild("Loot")

--==================================================
-- SETTINGS
--==================================================

local MIN_VALUE = 0
local MAX_VALUE = 60000

local ESP_ENABLED = true
local NPC_ESP_ENABLED = true

local SCAN_INTERVAL = 1.25
local LOOP_WAIT = 0.2

local VALUE_KEYS = {
    value = 1,
    worth = 2,
    cashvalue = 3,
    lootvalue = 4,
    sellvalue = 5,
    price = 6,
    amount = 7,
    reward = 8
}

local Connections = {}
local Running = true
local LootUpdateRequested = true

--==================================================
-- EXECUTOR GUI PARENT
--==================================================

local GuiParent

if type(gethui) == "function" then
    local ok, result = pcall(gethui)
    if ok and result then
        GuiParent = result
    end
end

GuiParent = GuiParent or PlayerGui

--==================================================
-- SHARED CLEANUP
--==================================================

local SharedEnvironment = _G

if type(getgenv) == "function" then
    local ok, environment = pcall(getgenv)

    if ok and type(environment) == "table" then
        SharedEnvironment = environment
    end
end

local CLEANUP_KEY = "__LootValueESP_ESPOnly_Shutdown"

local previousShutdown = SharedEnvironment[CLEANUP_KEY]

if type(previousShutdown) == "function" then
    pcall(previousShutdown)
end

local function GetCleanupRoots()
    local roots = {}
    local seen = {}

    local candidates = {
        workspace,
        PlayerGui,
        CoreGui,
        GuiParent
    }

    for _, root in ipairs(candidates) do
        if root and not seen[root] then
            seen[root] = true
            table.insert(roots, root)
        end
    end

    return roots
end

local function CleanupPreviousObjects()
    local names = {
        LootValueHighlight = true,
        LootValueBillboard = true,
        NPC_ESP_Highlight = true,
        NPC_ESP_Name = true
    }

    for _, root in ipairs(GetCleanupRoots()) do
        local ok, descendants = pcall(function()
            return root:GetDescendants()
        end)

        if ok then
            for _, object in ipairs(descendants) do
                if object:IsA("ScreenGui")
                    and object.Name == "LootValueESP" then

                    pcall(function()
                        object:Destroy()
                    end)

                elseif names[object.Name] then
                    pcall(function()
                        object:Destroy()
                    end)
                end
            end
        end
    end
end

CleanupPreviousObjects()

--==================================================
-- GUI
--==================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "LootValueESP"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = GuiParent

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.fromOffset(370, 386)
Main.Position = UDim2.new(0.5, -185, 0.5, -193)
Main.BackgroundColor3 = Color3.fromRGB(25, 27, 33)
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = ScreenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 9)
mainCorner.Parent = Main

--==================================================
-- HEADER
--==================================================

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 35)
Header.BackgroundColor3 = Color3.fromRGB(37, 40, 48)
Header.BorderSizePixel = 0
Header.Active = true
Header.Parent = Main

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 9)
headerCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -45, 1, 0)
Title.Position = UDim2.fromOffset(12, 0)
Title.BackgroundTransparency = 1
Title.Text = "LOOT VALUE ESP"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.TextSize = 14
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local CloseButton = Instance.new("TextButton")
CloseButton.Size = UDim2.fromOffset(35, 35)
CloseButton.Position = UDim2.new(1, -35, 0, 0)
CloseButton.BackgroundTransparency = 1
CloseButton.Text = "X"
CloseButton.TextColor3 = Color3.fromRGB(255, 90, 90)
CloseButton.TextSize = 15
CloseButton.Font = Enum.Font.GothamBold
CloseButton.Parent = Header

local function MakeLabel(text, position, size)
    local label = Instance.new("TextLabel")

    label.Position = position
    label.Size = size
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(225, 225, 225)
    label.TextSize = 12
    label.Font = Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Parent = Main

    return label
end

--==================================================
-- SEARCH 1
--==================================================

MakeLabel(
    "SEARCH NAME 1",
    UDim2.fromOffset(12, 42),
    UDim2.fromOffset(150, 18)
)

local SearchBox = Instance.new("TextBox")
SearchBox.Position = UDim2.fromOffset(12, 62)
SearchBox.Size = UDim2.new(1, -24, 0, 30)
SearchBox.BackgroundColor3 = Color3.fromRGB(42, 45, 53)
SearchBox.BorderSizePixel = 0
SearchBox.PlaceholderText = "Type first item name..."
SearchBox.PlaceholderColor3 = Color3.fromRGB(145, 145, 145)
SearchBox.Text = ""
SearchBox.TextColor3 = Color3.new(1, 1, 1)
SearchBox.TextSize = 12
SearchBox.Font = Enum.Font.Gotham
SearchBox.ClearTextOnFocus = false
SearchBox.Parent = Main

local searchCorner = Instance.new("UICorner")
searchCorner.CornerRadius = UDim.new(0, 6)
searchCorner.Parent = SearchBox

--==================================================
-- SEARCH 2 (INDEPENDENT)
--==================================================

MakeLabel(
    "SEARCH NAME 2",
    UDim2.fromOffset(12, 96),
    UDim2.fromOffset(150, 18)
)

local SearchBox2 = Instance.new("TextBox")
SearchBox2.Position = UDim2.fromOffset(12, 115)
SearchBox2.Size = UDim2.new(1, -24, 0, 30)
SearchBox2.BackgroundColor3 = Color3.fromRGB(42, 45, 53)
SearchBox2.BorderSizePixel = 0
SearchBox2.PlaceholderText = "Type another item name..."
SearchBox2.PlaceholderColor3 = Color3.fromRGB(145, 145, 145)
SearchBox2.Text = ""
SearchBox2.TextColor3 = Color3.new(1, 1, 1)
SearchBox2.TextSize = 12
SearchBox2.Font = Enum.Font.Gotham
SearchBox2.ClearTextOnFocus = false
SearchBox2.Parent = Main

local searchCorner2 = Instance.new("UICorner")
searchCorner2.CornerRadius = UDim.new(0, 6)
searchCorner2.Parent = SearchBox2

--==================================================
-- SLIDERS
--==================================================

local activeSlider
local MinSlider
local MaxSlider

local function CreateSlider(title, yPosition, initialValue, onChanged)
    local Row = Instance.new("Frame")
    Row.Position = UDim2.fromOffset(12, yPosition)
    Row.Size = UDim2.new(1, -24, 0, 45)
    Row.BackgroundTransparency = 1
    Row.Parent = Main

    local NameLabel = Instance.new("TextLabel")
    NameLabel.Size = UDim2.fromOffset(100, 18)
    NameLabel.BackgroundTransparency = 1
    NameLabel.Text = title
    NameLabel.TextColor3 = Color3.fromRGB(225, 225, 225)
    NameLabel.TextSize = 12
    NameLabel.Font = Enum.Font.GothamBold
    NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    NameLabel.Parent = Row

    local ValueLabel = Instance.new("TextLabel")
    ValueLabel.Position = UDim2.new(1, -100, 0, 0)
    ValueLabel.Size = UDim2.fromOffset(100, 18)
    ValueLabel.BackgroundTransparency = 1
    ValueLabel.TextColor3 = Color3.fromRGB(100, 210, 255)
    ValueLabel.TextSize = 12
    ValueLabel.Font = Enum.Font.GothamBold
    ValueLabel.TextXAlignment = Enum.TextXAlignment.Right
    ValueLabel.Parent = Row

    local Track = Instance.new("TextButton")
    Track.Position = UDim2.fromOffset(0, 25)
    Track.Size = UDim2.new(1, 0, 0, 7)
    Track.BackgroundColor3 = Color3.fromRGB(62, 65, 74)
    Track.BorderSizePixel = 0
    Track.Text = ""
    Track.AutoButtonColor = false
    Track.Parent = Row

    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = Track

    local Fill = Instance.new("Frame")
    Fill.Size = UDim2.new(0, 0, 1, 0)
    Fill.BackgroundColor3 = Color3.fromRGB(70, 170, 235)
    Fill.BorderSizePixel = 0
    Fill.Parent = Track

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = Fill

    local Knob = Instance.new("Frame")
    Knob.Size = UDim2.fromOffset(13, 13)
    Knob.AnchorPoint = Vector2.new(0.5, 0.5)
    Knob.BackgroundColor3 = Color3.new(1, 1, 1)
    Knob.BorderSizePixel = 0
    Knob.Parent = Track

    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = Knob

    local API = {}

    function API:SetValue(value)
        local currentValue = math.clamp(
            math.floor((value + 250) / 500) * 500,
            0,
            60000
        )

        local ratio = currentValue / 60000

        Fill.Size = UDim2.new(ratio, 0, 1, 0)
        Knob.Position = UDim2.new(ratio, 0, 0.5, 0)

        ValueLabel.Text = "$" .. tostring(currentValue)
    end

    local function SetFromX(x)
        local width = Track.AbsoluteSize.X

        if width <= 0 then
            return
        end

        local ratio = math.clamp(
            (x - Track.AbsolutePosition.X) / width,
            0,
            1
        )

        local proposed = math.clamp(
            math.floor((ratio * 60000 + 250) / 500) * 500,
            0,
            60000
        )

        local finalValue = onChanged(proposed)

        API:SetValue(finalValue or proposed)

        if MinSlider then
            MinSlider:SetValue(MIN_VALUE)
        end

        if MaxSlider then
            MaxSlider:SetValue(MAX_VALUE)
        end

        LootUpdateRequested = true
    end

    local function StartDrag(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            activeSlider = SetFromX
            SetFromX(input.Position.X)
        end
    end

    Track.InputBegan:Connect(StartDrag)
    Knob.InputBegan:Connect(StartDrag)
    Fill.InputBegan:Connect(StartDrag)

    API:SetValue(initialValue)

    return API
end

MinSlider = CreateSlider("MIN VALUE", 153, MIN_VALUE, function(value)
    MIN_VALUE = math.min(value, MAX_VALUE)
    return MIN_VALUE
end)

MaxSlider = CreateSlider("MAX VALUE", 203, MAX_VALUE, function(value)
    MAX_VALUE = math.max(value, MIN_VALUE)
    return MAX_VALUE
end)

--==================================================
-- LOOT TOGGLE
--==================================================

local ToggleButton = Instance.new("TextButton")
ToggleButton.Position = UDim2.fromOffset(12, 258)
ToggleButton.Size = UDim2.new(1, -24, 0, 30)
ToggleButton.BackgroundColor3 = Color3.fromRGB(45, 145, 95)
ToggleButton.BorderSizePixel = 0
ToggleButton.TextColor3 = Color3.new(1, 1, 1)
ToggleButton.TextSize = 12
ToggleButton.Font = Enum.Font.GothamBold
ToggleButton.Parent = Main

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 6)
toggleCorner.Parent = ToggleButton

local function RefreshToggle()
    ToggleButton.Text = ESP_ENABLED and "LOOT ESP: ON" or "LOOT ESP: OFF"

    ToggleButton.BackgroundColor3 = ESP_ENABLED
        and Color3.fromRGB(45, 145, 95)
        or Color3.fromRGB(155, 65, 65)
end

--==================================================
-- NPC TOGGLE
--==================================================

local NPCToggleButton = Instance.new("TextButton")
NPCToggleButton.Position = UDim2.fromOffset(12, 294)
NPCToggleButton.Size = UDim2.new(1, -24, 0, 30)
NPCToggleButton.BackgroundColor3 = Color3.fromRGB(45, 115, 175)
NPCToggleButton.BorderSizePixel = 0
NPCToggleButton.TextColor3 = Color3.new(1, 1, 1)
NPCToggleButton.TextSize = 12
NPCToggleButton.Font = Enum.Font.GothamBold
NPCToggleButton.Parent = Main

local npcToggleCorner = Instance.new("UICorner")
npcToggleCorner.CornerRadius = UDim.new(0, 6)
npcToggleCorner.Parent = NPCToggleButton

local function RefreshNPCToggle()
    NPCToggleButton.Text = NPC_ESP_ENABLED and "NPC ESP: ON" or "NPC ESP: OFF"

    NPCToggleButton.BackgroundColor3 = NPC_ESP_ENABLED
        and Color3.fromRGB(45, 115, 175)
        or Color3.fromRGB(100, 65, 65)
end

--==================================================
-- STATUS
--==================================================

local Status = MakeLabel(
    "Scanning items and NPCs...",
    UDim2.fromOffset(12, 332),
    UDim2.new(1, -24, 0, 18)
)

local Help = MakeLabel(
    "Either search matches independently; blank searches use MIN/MAX.",
    UDim2.fromOffset(12, 354),
    UDim2.new(1, -24, 0, 18)
)

Help.TextColor3 = Color3.fromRGB(150, 155, 165)
Help.TextSize = 10

--==================================================
-- GUI DRAG: HEADER ONLY
--==================================================

local dragging = false
local dragStart
local startPosition

Connections.HeaderInputBegan = Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        if input.Position.X < CloseButton.AbsolutePosition.X then
            dragging = true
            dragStart = input.Position
            startPosition = Main.Position
        end
    end
end)

Connections.InputChanged = UIS.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then

        local delta = input.Position - dragStart

        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end

    if activeSlider and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then

        activeSlider(input.Position.X)
    end
end)

Connections.InputEnded = UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = false
        activeSlider = nil
    end
end)

--==================================================
-- LOOT CACHE
--==================================================

local LootCache = {}
local ESPObjects = {}

local function DisconnectList(list)
    for _, connection in ipairs(list) do
        if connection and connection.Connected then
            pcall(function()
                connection:Disconnect()
            end)
        end
    end

    table.clear(list)
end

local function ToNumber(value)
    if type(value) == "number" then
        return value
    end

    if type(value) == "string" then
        return tonumber(value)
    end

    return nil
end

local function GetLootPart(item)
    if item:IsA("BasePart") then
        return item
    end

    if item:IsA("Model") and item.PrimaryPart then
        return item.PrimaryPart
    end

    return item:FindFirstChildWhichIsA("BasePart", true)
end

local function GetDisplayName(item)
    local displayName = item:GetAttribute("DisplayName")

    if type(displayName) == "string" and displayName ~= "" then
        return displayName
    end

    return item.Name
end

local function IsRelevantAttribute(name)
    local lowerName = string.lower(name)

    return VALUE_KEYS[lowerName] ~= nil
        or lowerName == "displayname"
end

local function RefreshLootCache(item)
    local data = LootCache[item]

    if not data then
        return
    end

    data.Dirty = false

    DisconnectList(data.Watchers)

    local objects = {item}

    for _, descendant in ipairs(item:GetDescendants()) do
        table.insert(objects, descendant)
    end

    local bestValue
    local bestPriority = math.huge

    local names = {}
    local seenNames = {}

    local function AddName(name)
        if type(name) ~= "string" or name == "" then
            return
        end

        local lowerName = string.lower(name)

        if not seenNames[lowerName] then
            seenNames[lowerName] = true
            table.insert(names, name)
        end
    end

    AddName(item.Name)

    local displayAttribute = item:GetAttribute("DisplayName")

    if type(displayAttribute) == "string" then
        AddName(displayAttribute)
    end

    for _, object in ipairs(objects) do
        -- Read attributes once and cache the result.
        for attributeName, attributeValue in pairs(object:GetAttributes()) do
            local priority = VALUE_KEYS[string.lower(attributeName)]

            if priority then
                local number = ToNumber(attributeValue)

                if number ~= nil and priority < bestPriority then
                    bestValue = number
                    bestPriority = priority
                end
            end
        end

        if object:IsA("ValueBase") then
            local lowerName = string.lower(object.Name)
            local priority = VALUE_KEYS[lowerName]

            if priority then
                local number = ToNumber(object.Value)

                if number ~= nil and priority < bestPriority then
                    bestValue = number
                    bestPriority = priority
                end
            end

            if object:IsA("StringValue") and lowerName == "displayname" then
                AddName(object.Value)
            end
        end

        -- Watch relevant attribute changes.
        local attributeConnection = object.AttributeChanged:Connect(function(attributeName)
            if IsRelevantAttribute(attributeName) then
                data.Dirty = true
            end
        end)

        table.insert(data.Watchers, attributeConnection)

        -- Watch values only when they can affect the cache.
        if object:IsA("ValueBase") then
            local lowerName = string.lower(object.Name)

            if VALUE_KEYS[lowerName]
                or (object:IsA("StringValue") and lowerName == "displayname") then

                local valueConnection = object.Changed:Connect(function()
                    data.Dirty = true
                end)

                table.insert(data.Watchers, valueConnection)
            end
        end

        -- Watch names that can affect prefix searching.
        if object == item or object:IsA("StringValue") then
            local nameConnection = object:GetPropertyChangedSignal("Name"):Connect(function()
                data.Dirty = true
            end)

            table.insert(data.Watchers, nameConnection)
        end
    end

    data.Value = bestValue or 0
    data.Names = names
    data.DisplayName = GetDisplayName(item)
    data.Part = GetLootPart(item)
end

local function RemoveLootESP(item)
    local data = ESPObjects[item]

    if not data then
        return
    end

    if data.Highlight then
        pcall(function()
            data.Highlight:Destroy()
        end)
    end

    if data.Billboard then
        pcall(function()
            data.Billboard:Destroy()
        end)
    end

    ESPObjects[item] = nil
end

local function RemoveLoot(item)
    local data = LootCache[item]

    if data then
        DisconnectList(data.Watchers)
        DisconnectList(data.TreeConnections)

        LootCache[item] = nil
    end

    RemoveLootESP(item)
end

local function RegisterLoot(item)
    if not item or LootCache[item] then
        return
    end

    local data = {
        Dirty = true,
        Value = 0,
        Names = {},
        DisplayName = item.Name,
        Part = nil,
        Watchers = {},
        TreeConnections = {}
    }

    LootCache[item] = data

    -- Structure changes invalidate the cached data.
    table.insert(data.TreeConnections, item.DescendantAdded:Connect(function()
        data.Dirty = true
    end))

    table.insert(data.TreeConnections, item.DescendantRemoving:Connect(function()
        data.Dirty = true
    end))

    RefreshLootCache(item)
end

--==================================================
-- LOOT ESP CREATION
--==================================================

local function CreateLootESP(item, value, displayName, adornee)
    if not adornee then
        return
    end

    local data = ESPObjects[item]

    if data and (
        not data.Highlight
        or not data.Highlight.Parent
        or not data.Billboard
        or not data.Billboard.Parent
    ) then
        RemoveLootESP(item)
        data = nil
    end

    if not data then
        local highlight = Instance.new("Highlight")
        highlight.Name = "LootValueHighlight"

        local highlightTarget =
            (item:IsA("Model") or item:IsA("BasePart"))
            and item
            or adornee

        highlight.Adornee = highlightTarget
        highlight.FillColor = Color3.fromRGB(70, 190, 255)
        highlight.OutlineColor = Color3.new(1, 1, 1)
        highlight.FillTransparency = 0.55
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = item

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "LootValueBillboard"
        billboard.Adornee = adornee
        billboard.Size = UDim2.fromOffset(180, 35)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = PlayerGui

        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(100, 220, 255)
        label.TextStrokeTransparency = 0.2
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.TextSize = 13
        label.Font = Enum.Font.GothamBold
        label.Parent = billboard

        data = {
            Highlight = highlight,
            Billboard = billboard,
            Label = label
        }

        ESPObjects[item] = data
    end

    if data.Billboard.Adornee ~= adornee then
        data.Billboard.Adornee = adornee
    end

    local text = displayName .. "  $" .. tostring(value)

    -- Do not rewrite the Text property unnecessarily.
    if data.Label.Text ~= text then
        data.Label.Text = text
    end
end

--==================================================
-- LOOT SEARCH
--==================================================

local function MatchesSearch(names, searchText)
    if searchText == "" then
        return true
    end

    for _, name in ipairs(names) do
        local lowerName = string.lower(tostring(name))

        if string.sub(lowerName, 1, #searchText) == searchText then
            return true
        end
    end

    return false
end

--==================================================
-- UPDATE LOOT ESP
--==================================================

local function UpdateLootESP()
    local searchText = string.lower(SearchBox.Text or "")
    searchText = string.match(searchText, "^%s*(.-)%s*$") or ""

    local searchText2 = string.lower(SearchBox2.Text or "")
    searchText2 = string.match(searchText2, "^%s*(.-)%s*$") or ""

    -- Either search box activates name searching.
    local searchingByName = searchText ~= "" or searchText2 ~= ""

    local foundCount = 0
    local totalCount = 0

    for item, data in pairs(LootCache) do
        if not item.Parent or not item:IsDescendantOf(LootFolder) then
            RemoveLoot(item)
        else
            totalCount += 1

            -- Rebuild cache only when the item changes.
            if data.Dirty then
                RefreshLootCache(item)
            end

            -- Independent search: matching either box is enough.
            local nameMatches

            if not searchingByName then
                nameMatches = true
            else
                nameMatches =
                    (searchText ~= "" and MatchesSearch(data.Names, searchText))
                    or
                    (searchText2 ~= "" and MatchesSearch(data.Names, searchText2))
            end

            -- Name search bypasses MIN/MAX.
            local valueMatches = searchingByName
                or (data.Value >= MIN_VALUE and data.Value <= MAX_VALUE)

            local part = data.Part

            if part and not part.Parent then
                data.Dirty = true
                part = nil
            end

            local shouldShow = ESP_ENABLED
                and nameMatches
                and valueMatches
                and part ~= nil

            if shouldShow then
                foundCount += 1

                CreateLootESP(
                    item,
                    data.Value,
                    data.DisplayName,
                    part
                )
            else
                RemoveLootESP(item)
            end
        end
    end

    return foundCount, totalCount
end

--==================================================
-- NPC ESP
--==================================================

local NPCModels = {}
local NPCESPObjects = {}

local function IsPlayerCharacter(model)
    return Players:GetPlayerFromCharacter(model) ~= nil
end

local function RegisterNPC(model)
    if not model or not model:IsA("Model") then
        return
    end

    if not model:FindFirstChildOfClass("Humanoid") then
        return
    end

    if IsPlayerCharacter(model) then
        return
    end

    NPCModels[model] = true
end

local function GetNPCPart(model)
    local head = model:FindFirstChild("Head")

    if head and head:IsA("BasePart") then
        return head
    end

    local root = model:FindFirstChild("HumanoidRootPart")

    if root and root:IsA("BasePart") then
        return root
    end

    if model.PrimaryPart then
        return model.PrimaryPart
    end

    return model:FindFirstChildWhichIsA("BasePart", true)
end

local function RemoveNPCESP(model)
    local data = NPCESPObjects[model]

    if not data then
        return
    end

    if data.Highlight then
        pcall(function()
            data.Highlight:Destroy()
        end)
    end

    if data.Billboard then
        pcall(function()
            data.Billboard:Destroy()
        end)
    end

    NPCESPObjects[model] = nil
end

local function CreateNPCESP(model, adornee)
    if not adornee then
        return
    end

    local data = NPCESPObjects[model]

    if data and (
        not data.Highlight
        or not data.Highlight.Parent
        or not data.Billboard
        or not data.Billboard.Parent
    ) then
        RemoveNPCESP(model)
        data = nil
    end

    if not data then
        local highlight = Instance.new("Highlight")
        highlight.Name = "NPC_ESP_Highlight"
        highlight.Adornee = model
        highlight.FillColor = Color3.fromRGB(255, 110, 65)
        highlight.OutlineColor = Color3.fromRGB(255, 220, 100)
        highlight.FillTransparency = 0.65
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = model

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "NPC_ESP_Name"
        billboard.Adornee = adornee
        billboard.Size = UDim2.fromOffset(180, 28)
        billboard.StudsOffset = Vector3.new(0, 2.5, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = PlayerGui

        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundTransparency = 1
        label.TextColor3 = Color3.fromRGB(255, 220, 100)
        label.TextStrokeTransparency = 0.15
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.TextSize = 14
        label.Font = Enum.Font.GothamBold
        label.Text = model.Name
        label.Parent = billboard

        data = {
            Highlight = highlight,
            Billboard = billboard,
            Label = label,
            Part = adornee
        }

        NPCESPObjects[model] = data
    else
        if data.Part ~= adornee then
            data.Part = adornee
            data.Billboard.Adornee = adornee
        end

        if data.Label.Text ~= model.Name then
            data.Label.Text = model.Name
        end
    end
end

--==================================================
-- UPDATE NPC ESP
--==================================================

local function UpdateNPCESP()
    local foundNPCs = 0

    for model in pairs(NPCModels) do
        local humanoid = model:FindFirstChildOfClass("Humanoid")

        local validNPC = model:IsDescendantOf(workspace)
            and humanoid ~= nil
            and not IsPlayerCharacter(model)

        if not validNPC then
            RemoveNPCESP(model)
            NPCModels[model] = nil

        elseif NPC_ESP_ENABLED then
            local currentESP = NPCESPObjects[model]
            local part = currentESP and currentESP.Part

            -- Search for a new part only when the cached one is invalid.
            if not part or not part.Parent or not part:IsDescendantOf(model) then
                part = GetNPCPart(model)
            end

            if part then
                CreateNPCESP(model, part)
                foundNPCs += 1
            else
                RemoveNPCESP(model)
            end

        else
            RemoveNPCESP(model)
        end
    end

    return foundNPCs
end

--==================================================
-- EVENT-BASED DETECTION
--==================================================

Connections.LootAdded = LootFolder.ChildAdded:Connect(function(item)
    RegisterLoot(item)
    LootUpdateRequested = true
end)

Connections.LootRemoved = LootFolder.ChildRemoved:Connect(function(item)
    RemoveLoot(item)
    LootUpdateRequested = true
end)

-- Register existing loot once.
for _, item in ipairs(LootFolder:GetChildren()) do
    RegisterLoot(item)
end

-- Initial NPC scan.
for _, object in ipairs(workspace:GetDescendants()) do
    if object:IsA("Humanoid") then
        local model = object.Parent

        if model and model:IsA("Model") then
            RegisterNPC(model)
        end
    end
end

-- Only inspect newly added models and humanoids after startup.
Connections.DescendantAdded = workspace.DescendantAdded:Connect(function(object)
    if object:IsA("Humanoid") then
        local model = object.Parent

        if model and model:IsA("Model") then
            task.defer(RegisterNPC, model)
        end

    elseif object:IsA("Model") then
        task.defer(RegisterNPC, object)
    end
end)

--==================================================
-- BUTTON EVENTS
--==================================================

Connections.LootToggle = ToggleButton.MouseButton1Click:Connect(function()
    ESP_ENABLED = not ESP_ENABLED

    RefreshToggle()
    LootUpdateRequested = true
end)

Connections.NPCToggle = NPCToggleButton.MouseButton1Click:Connect(function()
    NPC_ESP_ENABLED = not NPC_ESP_ENABLED

    RefreshNPCToggle()
end)

Connections.SearchChanged = SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    LootUpdateRequested = true
end)

-- Second search box event.
Connections.SearchChanged2 = SearchBox2:GetPropertyChangedSignal("Text"):Connect(function()
    LootUpdateRequested = true
end)

RefreshToggle()
RefreshNPCToggle()

--==================================================
-- SHUTDOWN
--==================================================

local function Shutdown()
    if not Running then
        return
    end

    Running = false

    for _, connection in pairs(Connections) do
        if connection and connection.Connected then
            pcall(function()
                connection:Disconnect()
            end)
        end
    end

    for item in pairs(LootCache) do
        RemoveLoot(item)
    end

    for item in pairs(ESPObjects) do
        RemoveLootESP(item)
    end

    for model in pairs(NPCESPObjects) do
        RemoveNPCESP(model)
    end

    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end

    if SharedEnvironment[CLEANUP_KEY] == Shutdown then
        SharedEnvironment[CLEANUP_KEY] = nil
    end
end

pcall(function()
    SharedEnvironment[CLEANUP_KEY] = Shutdown
end)

Connections.CloseButton = CloseButton.MouseButton1Click:Connect(Shutdown)

--==================================================
-- MAIN LOOP
--==================================================

task.spawn(function()
    local lastLootScan = 0
    local lastNPCScan = 0

    while Running and ScreenGui.Parent do
        local now = os.clock()

        if LootUpdateRequested or now - lastLootScan >= SCAN_INTERVAL then
            LootUpdateRequested = false
            lastLootScan = now

            local lootFound, lootTotal = UpdateLootESP()

            local statusText = string.format(
                "Loot: %d/%d",
                lootFound,
                lootTotal
            )

            if Status.Text ~= statusText then
                Status.Text = statusText
            end
        end

        if now - lastNPCScan >= SCAN_INTERVAL then
            lastNPCScan = now

            local npcFound = UpdateNPCESP()

            local statusText = string.format(
                "Loot: %s  |  NPC: %d",
                Status.Text:match("Loot: (.-)%s*|") or "0/0",
                npcFound
            )

            if Status.Text ~= statusText then
                Status.Text = statusText
            end
        end

        task.wait(LOOP_WAIT)
    end
end)
