-- Runs the production theme writer and image cache with doubles.
local Enum = { EasingStyle = { Quint = "Quint" }, EasingDirection = { Out = "Out" } }
local Color3 = { new = function(r, g, b) return { kind = "Color3", r, g, b } end }
local function typeof(value) return type(value) == "table" and value.kind or type(value) end
local Instance = { new = function() return {} end }
local tweens = {}
local Creator = { Objects = {}, Theme = {}, GetThemeProperty = function(key, theme) return theme[key] end }
function Creator.Tween(object, time, goal)
    local tween = { object = object, time = time, goal = goal, state = "new" }
    function tween:Play() self.state = "playing" end
    function tween:Cancel() self.state = "cancelled" end
    table.insert(tweens, tween)
    return tween
end
function Creator.AddThemeObject(object, properties, skip)
    local entry = Creator.Objects[object]
    if entry then for k, v in pairs(properties) do entry.Properties[k] = v end
    else Creator.Objects[object] = { Properties = properties } end
    if not skip then Creator.UpdateTheme(object, false) end
end
-- PRODUCTION
local function object() return { Alpha = 1, FindFirstChild = function() return nil end } end
Creator.Theme = { On = 0.25, Off = 0.85 }
local item = object()
Creator.AddThemeObject(item, { Alpha = "On" })
assert(item.Alpha == 0.25 and #tweens == 0, "registration writes at once")
Creator.SetThemeTag(item, { Alpha = "Off" }, 0.15)
assert(item.Alpha == 0.25 and #tweens == 1 and tweens[1].goal.Alpha == 0.85, "the animation starts from the old value")
Creator.SetThemeTag(item, { Alpha = "On" }, 0.15)
assert(tweens[1].state == "cancelled" and #tweens == 1, "going back cancels, and the value in place needs no tween")
Creator.SetThemeTag(item, { Alpha = "Off" }, 0.15)
Creator.Theme = { On = 0.5, Off = 0.7 }
Creator.UpdateTheme(nil, false)
assert(tweens[2].state == "cancelled" and item.Alpha == 0.7, "a theme change replaces a running animation")
item.Alpha = 0.699999988079071
Creator.SetThemeTag(item, { Alpha = "Off" })
assert(#tweens == 2, "single-precision rounding is not a change")

local files, requests, answer = {}, 0, { StatusCode = 200, Body = "png" }
local isfile = function(name) return files[name] ~= nil end
local writefile = function(name, body) files[name] = body end
local getcustomasset = function(name) assert(files[name]); return "asset:" .. name end
Creator.Request = function() requests += 1; return answer end
-- IMAGE
assert(Creator.CachedImage("https://a/1.png", "one") == "asset:one" and requests == 1)
assert(Creator.CachedImage("https://a/1.png", "one") == "asset:one" and requests == 1, "a saved image is not downloaded again")
answer = { StatusCode = 404, Body = "missing" }
assert(not pcall(Creator.CachedImage, "https://a/2.png", "two") and files.two == nil, "an error page is not saved")
assert(Creator.HashUrl("https://a/1.png") ~= Creator.HashUrl("https://a/2.png") and #Creator.HashUrl("") == 8)
print("Theme: real animations, cancellation, rounding; image cache: one download, failures not saved: passed")
