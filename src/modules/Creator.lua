local cloneref = (cloneref or clonereference or function(instance)
	return instance
end)

local RunService = cloneref(game:GetService("RunService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local TweenService = cloneref(game:GetService("TweenService"))
local LocalizationService = cloneref(game:GetService("LocalizationService"))
local HttpService = cloneref(game:GetService("HttpService"))

local DynamicShapeModule = require("./DynamicShape")

local RenderStepped = RunService.Heartbeat


local Icons = require("./LocalIcons")

Icons.SetIconsType("lucide")

local WindUI

local Creator
Creator = {
	Font = "rbxassetid://12187365364",
	Localization = nil,
	CanDraggable = true,
	Theme = nil,
	Themes = nil,
	Icons = Icons,
	Signals = {},
	InputBeganHandlers = {},
	InputBeganConnection = nil,
	-- Strong keys: Luau may collect the userdata of an Instance that no script references while the
	-- Instance still exists, so weak keys silently dropped live sidebar and topbar objects from theme
	-- updates. Creator.Sweep removes entries whose instance stayed parentless across two sweeps.
	Objects = {},
	LocalizationObjects = {},
	UIScale = 1,
	FontObjects = {},
	Language = string.match(LocalizationService.SystemLocaleId, "^[a-z]+"),
	Request = http_request or (syn and syn.request) or request,
	DefaultProperties = {
		ScreenGui = {
			ResetOnSpawn = false,
			ZIndexBehavior = "Sibling",
		},
		CanvasGroup = {
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(1, 1, 1),
		},
		Frame = {
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(1, 1, 1),
		},
		TextLabel = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Text = "",
			RichText = true,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 14,
		},
		TextButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			TextColor3 = Color3.new(1, 1, 1),
			TextSize = 14,
		},
		TextBox = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderColor3 = Color3.new(0, 0, 0),
			ClearTextOnFocus = false,
			Text = "",
			TextColor3 = Color3.new(0, 0, 0),
			TextSize = 14,
		},
		ImageLabel = {
			BackgroundTransparency = 1,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
		},
		ImageButton = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			AutoButtonColor = false,
		},
		UIListLayout = {
			SortOrder = "LayoutOrder",
		},
		ScrollingFrame = {
			ScrollBarImageTransparency = 1,
			BorderSizePixel = 0,
		},
		VideoFrame = {
			BorderSizePixel = 0,
		},
	},
	Colors = {
		Red = "#e53935",
		Orange = "#f57c00",
		Green = "#43a047",
		Blue = "#039be5",
		White = "#ffffff",
		Grey = "#484848",
	},
	ThemeFallbacks = nil,
	--[[Shapes = {
		["Square"] = "rbxassetid://82909646051652",
		["Square-Outline"] = "rbxassetid://72946211851948",

		["Squircle"] = "rbxassetid://80999662900595",
		["SquircleOutline"] = "rbxassetid://117788349049947",
		["Squircle-Outline"] = "rbxassetid://117817408534198",

		["SquircleOutline2"] = "rbxassetid://117817408534198",

		["Shadow-sm"] = "rbxassetid://84825982946844",

		["Squircle-TL-TR"] = "rbxassetid://73569156276236",
		["Squircle-BL-BR"] = "rbxassetid://93853842912264",
		["Squircle-TL-TR-Outline"] = "rbxassetid://136702870075563",
		["Squircle-BL-BR-Outline"] = "rbxassetid://75035847706564",

		["Glass-0.7"] = "rbxassetid://79047752995006",
		["Glass-1"] = "rbxassetid://97324581055162",
		["Glass-1.4"] = "rbxassetid://95071123641270",
	},]]
	ThemeChangeCallbacks = {},
}

function Creator.Init(WindUITable)
	WindUI = WindUITable

	Creator.ThemeFallbacks = require("../themes/Fallbacks")(Creator)

	Creator.UIScale = WindUITable.UIScale

	DynamicShapeModule:Init(Creator)
end

-- lesbhub:compact-start
function Creator.CompactSignals()
	for index = #Creator.Signals, 1, -1 do
		local connection = Creator.Signals[index]
		if not connection or not connection.Connected then
			table.remove(Creator.Signals, index)
		end
	end
end
-- lesbhub:compact-end

function Creator.AddSignal(Signal, Function)
	-- Compact only on the 64-connection boundary. Scanning every connect
	-- dominated startup when thousands of short-lived listeners accumulated.
	if #Creator.Signals >= 64 and #Creator.Signals % 64 == 0 then
		Creator.CompactSignals()
	end
	local conn = Signal:Connect(Function)
	table.insert(Creator.Signals, conn)
	return conn
end

function Creator.AddGlobalInputBegan(callback, pointerOnly)
	local handler = {
		Callback = callback,
		PointerOnly = pointerOnly == true,
		Connected = true,
	}
	table.insert(Creator.InputBeganHandlers, handler)

	if not Creator.InputBeganConnection or not Creator.InputBeganConnection.Connected then
		Creator.InputBeganConnection = Creator.AddSignal(UserInputService.InputBegan, function(input, gameProcessed)
			local pointer = input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			local focused = UserInputService:GetFocusedTextBox()

			for index = #Creator.InputBeganHandlers, 1, -1 do
				local entry = Creator.InputBeganHandlers[index]
				if not entry or not entry.Connected then
					table.remove(Creator.InputBeganHandlers, index)
				elseif not entry.PointerOnly or pointer then
					entry.Callback(input, gameProcessed, focused)
				end
			end
		end)
	end

	return {
		Disconnect = function()
			if not handler.Connected then
				return
			end
			handler.Connected = false
			handler.Callback = nil
		end,
	}
end

function Creator.DisconnectAll()
	for index = #Creator.Signals, 1, -1 do
		local connection = Creator.Signals[index]
		Creator.Signals[index] = nil
		if connection and connection.Connected then
			pcall(function()
				connection:Disconnect()
			end)
		end
	end
	table.clear(Creator.Signals)
	for _, handler in pairs(Creator.InputBeganHandlers) do
		handler.Connected = false
		handler.Callback = nil
	end
	table.clear(Creator.InputBeganHandlers)
	Creator.InputBeganConnection = nil

	if WindUI and WindUI.NotificationModule and WindUI.NotificationModule.DestroyAll then
		WindUI.NotificationModule.DestroyAll()
	end
	if WindUI then
		WindUI.CurrentInput = nil
	end

	table.clear(Creator.Objects)
	table.clear(Creator.LocalizationObjects)
	table.clear(Creator.FontObjects)
	table.clear(Creator.SweepSuspects)
	table.clear(Creator.ThemeChangeCallbacks)
end

function Creator.SafeCallback(Function, ...)
	if not Function then
		return
	end

	local Success, Event = pcall(Function, ...)
	if not Success then
		if WindUI and WindUI.Window and WindUI.Window.Debug then
			local _, i = Event:find(":%d+: ")

			warn("[ WindUI: DEBUG Mode ] " .. Event)

			return WindUI:Notify({
				Title = "DEBUG Mode: Error",
				Content = not i and Event or Event:sub(i + 1),
				Duration = 8,
			})
		end
	end
end

function Creator.Gradient(stops, props)
	if WindUI and WindUI.Gradient then
		return WindUI:Gradient(stops, props)
	end

	local colorSequence = {}
	local transparencySequence = {}

	for posStr, stop in next, stops do
		local position = tonumber(posStr)
		if position then
			position = math.clamp(position / 100, 0, 1)
			table.insert(colorSequence, ColorSequenceKeypoint.new(position, stop.Color))
			table.insert(transparencySequence, NumberSequenceKeypoint.new(position, stop.Transparency or 0))
		end
	end

	table.sort(colorSequence, function(a, b)
		return a.Time < b.Time
	end)
	table.sort(transparencySequence, function(a, b)
		return a.Time < b.Time
	end)

	if #colorSequence < 2 then
		error("ColorSequence requires at least 2 keypoints")
	end

	local gradientData = {
		Color = ColorSequence.new(colorSequence),
		Transparency = NumberSequence.new(transparencySequence),
	}

	if props then
		for k, v in pairs(props) do
			gradientData[k] = v
		end
	end

	return gradientData
end

function Creator.SetTheme(Theme)
	local PreviousTheme = Creator.Theme
	Creator.Theme = Theme
	Creator.UpdateTheme(nil, false)

	for _, Callback in next, Creator.ThemeChangeCallbacks do
		Creator.SafeCallback(Callback, Theme, PreviousTheme)
	end
end

function Creator.AddFontObject(Object)
	Creator.FontObjects[Object] = true
	local previous = Object.FontFace
	Object.FontFace = Font.new(Creator.Font, previous.Weight, previous.Style)
end

function Creator.UpdateFont(FontId)
	Creator.Font = FontId
	for object in pairs(Creator.FontObjects) do
		object.FontFace = Font.new(FontId, object.FontFace.Weight, object.FontFace.Style)
	end
end

function Creator.GetThemeProperty(Property, Theme)
	local function getValue(prop, themeTable)
		local value = themeTable[prop]

		if value == nil then
			return nil
		end

		if typeof(value) == "string" and string.sub(value, 1, 1) == "#" then
			return Color3.fromHex(value)
		end

		if typeof(value) == "Color3" then
			return value
		end

		if typeof(value) == "number" then
			return value
		end

		if typeof(value) == "table" and value.Color and value.Transparency then
			return value
		end

		if typeof(value) == "function" then
			return value(themeTable)
		end

		return value
	end

	local value = getValue(Property, Theme)
	if value ~= nil then
		if typeof(value) == "string" and string.sub(value, 1, 1) ~= "#" then
			local referencedValue = Creator.GetThemeProperty(value, Theme)
			if referencedValue ~= nil then
				return referencedValue
			end
		else
			return value
		end
	end

	local fallbackProperty = Creator.ThemeFallbacks[Property]
	if fallbackProperty ~= nil then
		if typeof(fallbackProperty) == "string" and string.sub(fallbackProperty, 1, 1) ~= "#" then
			return Creator.GetThemeProperty(fallbackProperty, Theme)
		else
			return getValue(Property, { [Property] = fallbackProperty })
		end
	end

	value = getValue(Property, Creator.Themes["Dark"])
	if value ~= nil then
		if typeof(value) == "string" and string.sub(value, 1, 1) ~= "#" then
			local referencedValue = Creator.GetThemeProperty(value, Creator.Themes["Dark"])
			if referencedValue ~= nil then
				return referencedValue
			end
		else
			return value
		end
	end

	if fallbackProperty ~= nil then
		if typeof(fallbackProperty) == "string" and string.sub(fallbackProperty, 1, 1) ~= "#" then
			return Creator.GetThemeProperty(fallbackProperty, Creator.Themes["Dark"])
		else
			return getValue(Property, { [Property] = fallbackProperty })
		end
	end

	return nil
end

-- lesbhub:sweep-start
-- Registries hold their instances strongly. A destroyed instance keeps Parent == nil for good, while one
-- being built is parented within the same frame, so an entry is dropped only when its instance was
-- parentless at two sweeps at least SweepInterval seconds apart. Registration triggers the sweep, so the
-- cost scales with UI churn and is nothing while the UI is idle.
Creator.SweepInterval = 10
Creator.SweepAt = 0
Creator.SweepSuspects = {}

function Creator.Sweep(now)
	now = now or os.clock()
	if now < Creator.SweepAt then
		return
	end
	Creator.SweepAt = now + Creator.SweepInterval
	local previous, suspects = Creator.SweepSuspects, {}
	for _, registry in ipairs({ Creator.Objects, Creator.FontObjects, Creator.LocalizationObjects }) do
		for object in pairs(registry) do
			if object.Parent == nil then
				if previous[object] then
					registry[object] = nil
				else
					suspects[object] = true
				end
			end
		end
	end
	Creator.SweepSuspects = suspects
end
-- lesbhub:sweep-end

function Creator.AddThemeObject(Object, Properties, skipUpdate)
	if Creator.Objects[Object] then
		for prop, value in pairs(Properties) do
			Creator.Objects[Object].Properties[prop] = value
		end
	else
		Creator.Sweep()
		Creator.Objects[Object] = { Properties = Properties }
	end

	if not skipUpdate then
		Creator.UpdateTheme(Object, false)
	end
	return Object
end

function Creator.AddLangObject(object)
	local translationId = Creator.LocalizationObjects[object]
	if not translationId then
		return
	end

	Creator.SetLangForObject(object)
	return object
end

-- lesbhub:theme-start
local function StopThemeTween(objData, Property)
	local running = objData.Tweens and objData.Tweens[Property]
	if running then
		objData.Tweens[Property] = nil
		running:Cancel()
	end
end

-- Writes a colour or number now, or animates it when TweenArgs is set. A newer value always replaces
-- the animation still running for that property, and a value already in place starts nothing.
local function WriteThemeValue(object, objData, Property, value, TweenArgs)
	StopThemeTween(objData, Property)
	local current = object[Property]
	if current == value or (type(value) == "number" and math.abs(current - value) < 0.0001) then
		return
	end
	if TweenArgs then
		local running = Creator.Tween(object, TweenArgs[1], { [Property] = value }, TweenArgs[2], TweenArgs[3])
		objData.Tweens = objData.Tweens or {}
		objData.Tweens[Property] = running
		running:Play()
	else
		object[Property] = value
	end
end

function Creator.UpdateTheme(TargetObject, isTween, isTweenTarget, Duration, EasingStyle, EasingDirection)
	local TweenArgs
	if isTweenTarget then
		TweenArgs = {
			Duration or 0.2,
			EasingStyle or Enum.EasingStyle.Quint,
			EasingDirection or Enum.EasingDirection.Out,
		}
	elseif isTween then
		TweenArgs = { 0.08 }
	end

	local function ApplyTheme(object, objData)
		for Property, ColorKey in pairs(objData.Properties or {}) do
			local value = Creator.GetThemeProperty(ColorKey, Creator.Theme)
			local gradient = object:FindFirstChild("LibraryGradient")
			if typeof(value) == "table" and value.Color and value.Transparency then
				StopThemeTween(objData, Property)
				object[Property] = Color3.new(1, 1, 1)

				if not gradient then
					gradient = Instance.new("UIGradient")
					gradient.Name = "LibraryGradient"
					gradient.Parent = object
				end

				gradient.Color = value.Color
				gradient.Transparency = value.Transparency

				for prop, propValue in pairs(value) do
					if prop ~= "Color" and prop ~= "Transparency" and gradient[prop] ~= nil then
						gradient[prop] = propValue
					end
				end
			else
				if gradient and (value == nil or typeof(value) == "Color3") then
					gradient:Destroy()
				end
				if typeof(value) == "Color3" or typeof(value) == "number" then
					WriteThemeValue(object, objData, Property, value, TweenArgs)
				end
			end
		end
	end

	if TargetObject then
		local objData = Creator.Objects[TargetObject]
		if objData then
			ApplyTheme(TargetObject, objData)
		end
	else
		for object, objData in pairs(Creator.Objects) do
			ApplyTheme(object, objData)
		end
	end
end

function Creator.SetThemeTag(Object, ThemeTag, Duration, EasingStyle, EasingDirection)
	-- Register without applying: writing the final value here would leave the animation nothing to show.
	Creator.AddThemeObject(Object, ThemeTag, true)
	Creator.UpdateTheme(Object, false, true, Duration, EasingStyle, EasingDirection)
end
-- lesbhub:theme-end

function Creator.SetLangForObject(object)
	if Creator.Localization and Creator.Localization.Enabled then
		local translationId = Creator.LocalizationObjects[object]
		if not translationId then
			return
		end

		local translations = Creator.Localization.Translations[Creator.Language]
		if translations and translations[translationId] then
			object.Text = translations[translationId]
		else
			local enTranslations = Creator.Localization
					and Creator.Localization.Translations
					and Creator.Localization.Translations.en
				or nil
			if enTranslations and enTranslations[translationId] then
				object.Text = enTranslations[translationId]
			else
				object.Text = "[" .. translationId .. "]"
			end
		end
	end
end

function Creator:ChangeTranslationKey(object, newKey)
	if Creator.Localization and Creator.Localization.Enabled then
		local parsedKey = type(newKey) == "string"
			and string.match(newKey, "^" .. Creator.Localization.Prefix .. "(.+)")
		if parsedKey then
			Creator.LocalizationObjects[object] = parsedKey
			Creator.SetLangForObject(object)
		end
	end
end

function Creator.UpdateLang(newLang)
	if newLang then
		Creator.Language = newLang
	end

	for object in pairs(Creator.LocalizationObjects) do
		if object.Parent ~= nil then
			Creator.SetLangForObject(object)
		else
			Creator.LocalizationObjects[object] = nil
		end
	end
end

function Creator.SetLanguage(lang)
	Creator.Language = lang
	Creator.UpdateLang()
end

function Creator.Icon(Icon, formatdefault)
	local IconData = Icons.Icon2(Icon, nil, formatdefault ~= false)
	if IconData == nil then
		return {
			"",
			{
				ImageRectPosition = Vector2.new(0, 0),
				ImageRectSize = Vector2.new(0, 0),
			},
		}
	end
	return IconData
end

function Creator.AddIcons(packName, iconsData)
	return Icons.AddIcons(packName, iconsData)
end

function Creator.New(Name, Properties, Children)
	local Object = Instance.new(Name)

	for Name, Value in next, Creator.DefaultProperties[Name] or {} do
		Object[Name] = Value
	end

	for Name, Value in next, Properties or {} do
		if Name ~= "ThemeTag" then
			Object[Name] = Value
		end
		if Creator.Localization and Creator.Localization.Enabled and Name == "Text" and type(Value) == "string" then
			local TranslationId = string.match(Value, "^" .. Creator.Localization.Prefix .. "(.+)")
			if TranslationId then
				Creator.LocalizationObjects[Object] = TranslationId
				Creator.SetLangForObject(Object)
			end
		end
	end

	for _, Child in next, Children or {} do
		Child.Parent = Object
	end

	if Properties and Properties.ThemeTag then
		Creator.AddThemeObject(Object, Properties.ThemeTag)
	end
	if Properties and Properties.FontFace then
		Creator.AddFontObject(Object)
	end
	return Object
end

function Creator.Tween(Object, Time, Properties, ...)
	return TweenService:Create(Object, TweenInfo.new(Time, ...), Properties)
end

--[[function Creator.NewRoundFrame(Radius, Type, Properties, Children, isButton, ReturnTable)
	local function getImageForType(shapeType)
		return Creator.Shapes[shapeType]
	end

	local function getSliceCenterForType(shapeType)
		return not table.find({ "Shadow-sm", "Glass-0.7", "Glass-1", "Glass-1.4" }, shapeType)
				and Rect.new(512 / 2, 512 / 2, 512 / 2, 512 / 2)
			or Rect.new(512, 512, 512, 512)
	end

	local Image = Creator.New(isButton and "ImageButton" or "ImageLabel", {
		Image = getImageForType(Type),
		ScaleType = "Slice",
		SliceCenter = getSliceCenterForType(Type),
		SliceScale = 1,
		BackgroundTransparency = 1,
		ThemeTag = Properties.ThemeTag and Properties.ThemeTag,
	}, Children)

	for k, v in pairs(Properties or {}) do
		if k ~= "ThemeTag" then
			Image[k] = v
		end
	end

	local function UpdateSliceScale(newRadius)
		local sliceScale = not table.find({ "Shadow-sm", "Glass-0.7", "Glass-1", "Glass-1.4" }, Type)
				and (newRadius / (512 / 2))
			or (newRadius / 512)
		Image.SliceScale = math.max(sliceScale, 0.0001)
	end

	local Wrapper = {}

	function Wrapper:SetRadius(newRadius)
		UpdateSliceScale(newRadius)
	end

	function Wrapper:SetType(newType)
		Type = newType
		Image.Image = getImageForType(newType)
		Image.SliceCenter = getSliceCenterForType(newType)
		UpdateSliceScale(Radius)
	end

	function Wrapper:UpdateShape(newRadius, newType)
		if newType then
			Type = newType
			Image.Image = getImageForType(newType)
			Image.SliceCenter = getSliceCenterForType(newType)
		end
		if newRadius then
			Radius = newRadius
		end
		UpdateSliceScale(Radius)
	end

	function Wrapper:GetRadius()
		return Radius
	end

	function Wrapper:GetType()
		return Type
	end

	UpdateSliceScale(Radius)

	return Image, ReturnTable and Wrapper or nil
end]]

function Creator.NewRoundFrame(Radius, Type, Properties, Children, IsButton, ReturnTable)
	return DynamicShapeModule:New(Radius, Type, Properties, Children, IsButton, nil)
end

-- Replaces shape images (original asset id -> replacement, "" hides) for new shapes and, under `roots`,
-- for existing ones. An empty map restores the originals.
function Creator.SetShapeOverrides(map, roots)
	DynamicShapeModule.SetOverrides(map, roots)
end

local New = Creator.New
local Tween = Creator.Tween

function Creator.SetDraggable(can)
	Creator.CanDraggable = can
end

function Creator.Drag(mainFrame, dragFrames, ondrag)
	local CurInput = WindUI.GenerateGUID()

	local currentDragFrame = nil
	local dragging = false
	local dragStart, startPos
	local activeInput = nil

	local DragModule = {
		CanDraggable = true,
	}

	if not dragFrames or typeof(dragFrames) ~= "table" then
		dragFrames = { mainFrame }
	end

	local function update(input)
		if not dragging or not DragModule.CanDraggable then
			return
		end

		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end

	for _, dragFrame in pairs(dragFrames) do
		Creator.AddSignal(dragFrame.InputBegan, function(input)
			if not DragModule.CanDraggable or dragging then
				return
			end

			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				if WindUI and WindUI.CurrentInput and WindUI.CurrentInput ~= CurInput then
					return
				end

				WindUI.CurrentInput = CurInput

				dragging = true
				activeInput = input
				currentDragFrame = dragFrame
				dragStart = input.Position
				startPos = mainFrame.Position

				if ondrag and typeof(ondrag) == "function" then
					ondrag(true, currentDragFrame)
				end
			end
		end)
	end

	Creator.AddSignal(UserInputService.InputChanged, function(input)
		if not dragging then
			return
		end
		if WindUI.CurrentInput and WindUI.CurrentInput ~= CurInput then
			return
		end

		if activeInput.UserInputType == Enum.UserInputType.MouseButton1 then
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				update(input)
			end
		elseif activeInput.UserInputType == Enum.UserInputType.Touch then
			if input == activeInput then
				update(input)
			end
		end
	end)

	Creator.AddSignal(UserInputService.InputEnded, function(input)
		if not dragging or WindUI.CurrentInput ~= CurInput then
			return
		end

		if
			input == activeInput
			or (
				activeInput.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1
			)
		then
			WindUI.CurrentInput = nil
			dragging = false
			activeInput = nil
			currentDragFrame = nil

			if ondrag and typeof(ondrag) == "function" then
				ondrag(false, nil)
			end
		end
	end)

	function DragModule:Set(v)
		DragModule.CanDraggable = v
	end

	return DragModule
end

Icons.Init(New, "Icon")

function Creator.SanitizeFilename(url)
	local filename = url:match("([^/]+)$") or url

	filename = filename:gsub("%.[^%.]+$", "")

	filename = filename:gsub("[^%w%-_]", "_")

	if #filename > 50 then
		filename = filename:sub(1, 50)
	end

	return filename
end

-- lesbhub:image-cache-start
function Creator.HashUrl(url)
	local hash = 5381
	for index = 1, #url do
		hash = (hash * 33 + string.byte(url, index)) % 4294967296
	end
	return string.format("%08x", hash)
end

-- Returns an asset for a remote image. Downloads it once, and only saves a successful response.
function Creator.CachedImage(url, fileName)
	if not (isfile and isfile(fileName)) then
		if not Creator.Request then
			error("this executor has no request function", 0)
		end
		local response = Creator.Request({ Url = url, Method = "GET" })
		local status = response and tonumber(response.StatusCode)
		if not response or (status and (status < 200 or status > 299)) or type(response.Body) ~= "string" or response.Body == "" then
			error("download failed (HTTP " .. tostring(status) .. ")", 0)
		end
		writefile(fileName, response.Body)
	end
	return getcustomasset(fileName)
end
-- lesbhub:image-cache-end

function Creator.Image(Img, Name, Corner, Folder, Type, IsThemeTag, Themed, ThemeTagName)
	Folder = Folder or "Temp"
	Name = Creator.SanitizeFilename(Name)

	local ImageFrame = New("Frame", {
		Size = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1,
	})
	if Icons.Icon2(Img) then
		local IconLabel = Icons.Image({
			Icon = Img,
			Size = UDim2.new(1, 0, 1, 0),
			Colors = {
				(IsThemeTag and (ThemeTagName or "Icon") or false),
				"Button",
			},
		}).IconFrame
		IconLabel.Parent = ImageFrame
		return ImageFrame
	end

	New("ImageLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ScaleType = "Crop",
		ThemeTag = Themed and {
			ImageColor3 = IsThemeTag and (ThemeTagName or "Icon") or nil,
		} or nil,
		Parent = ImageFrame,
	}, {
		New("UICorner", {
			CornerRadius = UDim.new(0, Corner),
		}),
	})
	if string.find(Img, "http") and not string.find(Img, "roblox.com") then
		-- The file name carries the URL, so a saved image is reused and a new URL is never shown as the old one.
		local FileName = "WindUI/" .. Folder .. "/assets/." .. Type .. "-" .. Name .. "-" .. Creator.HashUrl(Img) .. ".png"
		task.spawn(function()
			local success, asset = pcall(Creator.CachedImage, Img, FileName)
			if success then
				if ImageFrame.Parent or ImageFrame:FindFirstChild("ImageLabel") then
					ImageFrame.ImageLabel.Image = asset
				end
			else
				warn(string.format("[ WindUI.Creator ] Failed to load image '%s': %s", Img, tostring(asset)))
				ImageFrame:Destroy()
			end
		end)
	elseif Img == "" then
		ImageFrame.Visible = false
	else
		ImageFrame.ImageLabel.Image = Img
	end

	return ImageFrame
end

function Creator.Color3ToHSB(color)
	local r, g, b = color.R, color.G, color.B
	local max = math.max(r, g, b)
	local min = math.min(r, g, b)
	local delta = max - min

	local h = 0
	if delta ~= 0 then
		if max == r then
			h = (g - b) / delta % 6
		elseif max == g then
			h = (b - r) / delta + 2
		else
			h = (r - g) / delta + 4
		end
		h = h * 60
	else
		h = 0
	end

	local s = (max == 0) and 0 or (delta / max)
	local v = max

	return {
		h = math.floor(h + 0.5),
		s = s,
		b = v,
	}
end

function Creator.GetPerceivedBrightness(color)
	local r = color.R
	local g = color.G
	local b = color.B
	return 0.299 * r + 0.587 * g + 0.114 * b
end

function Creator.GetTextColorForHSB(color, contrast)
	local hsb = Creator.Color3ToHSB(color)
	local h, s, b = hsb.h, hsb.s, hsb.b
	if Creator.GetPerceivedBrightness(color) > (contrast or 0.5) then
		return Color3.fromHSV(h / 360, 0, 0.05)
	else
		return Color3.fromHSV(h / 360, 0, 0.98)
	end
end

function Creator.GetAverageColor(gradient)
	local r, g, b = 0, 0, 0
	local keypoints = gradient.Color.Keypoints
	for _, k in ipairs(keypoints) do
		-- bruh
		r = r + k.Value.R
		g = g + k.Value.G
		b = b + k.Value.B
	end
	local n = #keypoints
	return Color3.new(r / n, g / n, b / n)
end

function Creator:GenerateUniqueID()
	return HttpService:GenerateGUID(false)
end

function Creator:OnThemeChange(callback)
	if typeof(callback) ~= "function" then
		return
	end

	local id = HttpService:GenerateGUID(false)
	Creator.ThemeChangeCallbacks[id] = callback

	return {
		Disconnect = function()
			Creator.ThemeChangeCallbacks[id] = nil
		end,
	}
end

function Creator:AddColor(base, add, weight)
	weight = math.clamp(weight or 1, 0, 1)
	if typeof(add) == "string" then
		add = Color3.fromHex(add)
	end

	return function(theme)
		local baseColor
		if typeof(base) == "string" and string.sub(base, 1, 1) ~= "#" then
			baseColor = Creator.GetThemeProperty(base, theme)
		elseif typeof(base) == "string" then
			baseColor = Color3.fromHex(base)
		else
			baseColor = base
		end

		if not baseColor or typeof(baseColor) ~= "Color3" then
			return nil
		end

		return Color3.new(
			math.clamp(baseColor.R + add.R * weight, 0, 1),
			math.clamp(baseColor.G + add.G * weight, 0, 1),
			math.clamp(baseColor.B + add.B * weight, 0, 1)
		)
	end
end

function Creator:GetElementPosition(elements, targetIndex, isHStack)
	if type(targetIndex) ~= "number" or targetIndex ~= math.floor(targetIndex) then
		return nil, 1
	end

	-- local maxIndex = 0
	-- for k,_ in next, elements do
	--     if type(k) == "number" and k > maxIndex then maxIndex = k end
	-- end

	local maxIndex = #elements
	--print(maxIndex)

	if maxIndex == 0 or targetIndex < 1 or targetIndex > maxIndex then
		return nil, 2
	end

	local function isDelimiter(el)
		if el == nil then
			return true
		end
		local t = el.__type
		return t == "Divider" or t == "Space" or t == "Section"
	end

	if isDelimiter(elements[targetIndex]) then
		return nil, 3
	end

	local first = isDelimiter(elements[targetIndex - 1])
	local last = isDelimiter(elements[targetIndex + 1])
	if first and last then return "Squircle" end
	if first then return isHStack and "SquircleH-TL-TR" or "Squircle-TL-TR" end
	if last then return isHStack and "SquircleH-BL-BR" or "Squircle-BL-BR" end
	return "Square"
end

return Creator
