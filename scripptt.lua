--[[
    Information:

    - Inspired by `https://github.com/Averiias/Universal-SilentAim/blob/main/main.lua`

    You can combine methods. Simply separate them with a comma. For example: "Target,UnitRay"
    -> Make sure you use the supported methods exactly (Capitalisation matters!)
]]

-- // Dependencies
local Library, AimingTab, _ = loadstring(game:HttpGet("https://raw.githubusercontent.com/Stefanuk12/Aiming/main/GUI.lua"))()
local Aiming = loadstring(game:HttpGet("https://raw.githubusercontent.com/Stefanuk12/Aiming/main/Load.lua"))()("Module")
local AimingChecks = Aiming.Checks
local AimingSelected = Aiming.Selected
local AimingSettingsIgnored = Aiming.Settings.Ignored
local AimingSettingsIgnoredPlayers = Aiming.Settings.Ignored.Players
local AimingSettingsIgnoredWhitelistMode = AimingSettingsIgnored.WhitelistMode

-- // Styling - GODLIKE NEON UI SUITE
local U = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer and LocalPlayer:GetMouse()
local RenderStepped = RunService.RenderStepped

local GL_STATES = {
    GradientCache = {},
    CornerCache = {},
    StrokeCache = {},
    GlowCache = {},
    Particles = {},
    HoverTweens = {},
    Hue = 0,
    Window = nil,
    AnimConnection = nil,
    ParallaxConnection = nil,
    Applied = false
}

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function lerpColor(c1, c2, t)
    return Color3.new(lerp(c1.R, c2.R, t), lerp(c1.G, c2.G, t), lerp(c1.B, c2.B, t))
end

local function colorFromHsvClamped(h, s, v)
    return Color3.fromHSV(math.clamp(h % 1, 0, 1), math.clamp(s, 0, 1), math.clamp(v, 0, 1))
end

local function pcallNew(class, props)
    local ok, inst = pcall(function()
        local i = Instance.new(class)
        for k, v in next, props do
            pcall(function() i[k] = v end)
        end
        return i
    end)
    return ok and inst or nil
end

local function GL_RainbowLoop()
    if GL_STATES.AnimConnection then return end
    local pulseT = 0
    local rainbowHueAcc = 0.62

    GL_STATES.AnimConnection = RenderStepped:Connect(function(dt)
        rainbowHueAcc = (rainbowHueAcc + (dt / 7.5)) % 1
        GL_STATES.Hue = rainbowHueAcc
        pulseT = pulseT + dt

        local rainbowAccent = colorFromHsvClamped(rainbowHueAcc, 0.75, 1)
        local darkerRainbow = Library:GetDarkerColor(rainbowAccent)
        Library.AccentColor = rainbowAccent
        Library.AccentColorDark = darkerRainbow
        local accentBias = colorFromHsvClamped((rainbowHueAcc + 0.02) % 1, 0.8, 1)

        for Inst, Data in next, GL_STATES.GlowCache do
            pcall(function()
                if not Inst or not Inst.Parent then
                    GL_STATES.GlowCache[Inst] = nil
                    return
                end
                local pulse = (math.sin(pulseT * 3 + Data.Offset) * 0.4 + 0.6)
                if Data.IsInteractive then
                    local isHovered = Data.Hovered
                    local targetTrans = isHovered and 0.1 or 0.55
                    local targetThick = isHovered and 2.3 or 1.1
                    Data.Stroke.Transparency = lerp(Data.Stroke.Transparency, targetTrans, 0.18)
                    Data.Stroke.Thickness = lerp(Data.Stroke.Thickness, targetThick, 0.18)
                    Data.Stroke.Color = isHovered and accentBias or colorFromHsvClamped((rainbowHueAcc + Data.Offset) % 1, 0.5, 0.75)
                else
                    Data.Stroke.Transparency = 0.55 + (pulse * 0.1)
                    Data.Stroke.Thickness = 1 + (pulse * 0.25)
                    Data.Stroke.Color = colorFromHsvClamped((rainbowHueAcc + Data.Offset) % 1, 0.45, 0.8)
                end
            end)
        end

        for Inst, Data in next, GL_STATES.HoverTweens do
            pcall(function()
                if not Inst or not Inst.Parent then
                    GL_STATES.HoverTweens[Inst] = nil
                    return
                end
                local hover = Data.Hovered
                if Inst:IsA("GuiObject") and Data.BaseSize then
                    local sX = Data.BaseSize.X.Offset * (hover and 1.025 or 1)
                    local sY = Data.BaseSize.Y.Offset * (hover and 1.025 or 1)
                    Inst.Size = UDim2.new(Data.BaseSize.X.Scale, sX, Data.BaseSize.Y.Scale, sY)
                end
            end)
        end
    end)
end

local function GL_Parallax(Window)
    if not Window or GL_STATES.ParallaxConnection then return end
    GL_STATES.ParallaxConnection = RenderStepped:Connect(function()
        pcall(function()
            if not Mouse then return end
            local vpX = Mouse.X or 0
            local vpY = Mouse.Y or 0
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
            local centerX = vp.X / 2
            local centerY = vp.Y / 2
            local dx = ((vpX - centerX) / centerX) * 7
            local dy = ((vpY - centerY) / centerY) * 5
            if not GL_STATES.BaseWindowPosition then
                GL_STATES.BaseWindowPosition = Window.Position
            end
            local Base = GL_STATES.BaseWindowPosition
            Window.Position = UDim2.new(Base.X.Scale, Base.X.Offset + dx, Base.Y.Scale, Base.Y.Offset + dy)
        end)
    end)
end

local function GL_SpawnParticles(ScreenGui)
    local Holder = pcallNew("Frame", {
        Name = "GL_Particles",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = -128,
        Parent = ScreenGui
    })
    if not Holder then return end

    for i = 1, 52 do
        local size = math.random(2, 6)
        local p = pcallNew("Frame", {
            Name = "P_" .. tostring(i),
            BackgroundColor3 = colorFromHsvClamped(math.random(), 0.8, 1),
            Size = UDim2.fromOffset(size, size),
            BorderSizePixel = 0,
            Position = UDim2.new(math.random(), 0, math.random(), 0),
            BackgroundTransparency = 0.55,
            ZIndex = -128,
            Parent = Holder
        })
        if p then
            pcall(function()
                local cr = Instance.new("UICorner")
                cr.CornerRadius = UDim.new(1, 0)
                cr.Parent = p
            end)
            table.insert(GL_STATES.Particles, {
                Frame = p,
                VelX = (math.random() - 0.5) * 0.22,
                VelY = (math.random() - 0.5) * 0.22,
                Lif = math.random(3, 10),
                Offset = math.random()
            })
        end
    end

    spawn(function()
        while Holder.Parent do
            local step = wait(0.033)
            for idx, PD in ipairs(GL_STATES.Particles) do
                local p = PD.Frame
                if not p or not p.Parent then continue end
                pcall(function()
                    PD.Lif = PD.Lif - step
                    local px = p.Position.X.Scale
                    local py = p.Position.Y.Scale
                    if PD.Lif <= 0 or px < -0.1 or px > 1.1 or py < -0.1 or py > 1.1 then
                        p.Position = UDim2.new(math.random(), 0, math.random(), 0)
                        PD.VelX = (math.random() - 0.5) * 0.22
                        PD.VelY = (math.random() - 0.5) * 0.22
                        PD.Lif = math.random(3, 10)
                    end
                    local hueShift = (GL_STATES.Hue + PD.Offset) % 1
                    p.BackgroundColor3 = colorFromHsvClamped(hueShift, 0.75, 1)
                    p.BackgroundTransparency = 0.45 + (math.sin(os.clock() * 2 + PD.Offset * 6) * 0.35)
                    local curX = p.Position.X.Scale + PD.VelX * 0.015
                    local curY = p.Position.Y.Scale + PD.VelY * 0.015
                    p.Position = UDim2.new(curX, 0, curY, 0)
                end)
            end
        end
    end)
end

local function GL_DropShadow(Parent, radius)
    radius = radius or 24
    local Shadow = pcallNew("ImageLabel", {
        Name = "GL_DropShadow",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, radius * 2, 1, radius * 2),
        Position = UDim2.new(0, -radius, 0, -radius),
        Image = "rbxassetid://1316045217",
        ImageTransparency = 0.33,
        ImageColor3 = Color3.new(0, 0, 0),
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(10, 10, 118, 118),
        ZIndex = math.max(1, (Parent.ZIndex or 1) - 1),
        Parent = Parent
    })
    return Shadow
end

local function GODLIKE_ApplyVisualUpgrade()
    Library.Font = Enum.Font.GothamMedium

    local BaseTheme = {
        BackgroundColor = Color3.fromHex("#070012"),
        MainColor       = Color3.fromHex("#130a26"),
        OutlineColor    = Color3.fromHex("#3d1f63"),
        FontColor       = Color3.fromHex("#f7ecff"),
        AccentColor     = Color3.fromHex("#c026ff")
    }
    for Key, Value in next, BaseTheme do
        Library[Key] = Value
    end
    Library.AccentColorDark = Library:GetDarkerColor(BaseTheme.AccentColor)
    Library:UpdateColorsUsingRegistry()

    local ScreenGui = Library.ScreenGui
    if not ScreenGui then return end

    local Window = nil
    pcall(function()
        Window = ScreenGui:FindFirstChildWhichIsA("Frame")
        if not Window then
            for _, child in ipairs(ScreenGui:GetChildren()) do
                if child:IsA("Frame") then Window = child; break end
            end
        end
    end)
    if not Window then return end
    GL_STATES.Window = Window

    if not GL_STATES.Applied then
        pcall(function() GL_DropShadow(Window, 32) end)

        pcall(function()
            local TitleGlow = pcallNew("Frame", {
                Name = "GL_TitleGlow",
                BackgroundTransparency = 0.38,
                BackgroundColor3 = Library.AccentColor,
                Size = UDim2.new(1, 0, 0, 3),
                Position = UDim2.new(0, 0, 0, 0),
                ZIndex = (Window.ZIndex or 1) + 1,
                Parent = Window
            })
            if TitleGlow then
                local grad = Instance.new("UIGradient")
                grad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromHSV(0.75, 1, 1)),
                    ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.9, 1, 1)),
                    ColorSequenceKeypoint.new(0.66, Color3.fromHSV(0.05, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromHSV(0.55, 1, 1))
                })
                grad.Rotation = 0
                grad.Parent = TitleGlow
            end
        end)

        pcall(function()
            local BottomGlow = pcallNew("Frame", {
                Name = "GL_BottomGlow",
                BackgroundTransparency = 0.38,
                BackgroundColor3 = Library.AccentColor,
                Size = UDim2.new(1, 0, 0, 3),
                Position = UDim2.new(0, 0, 1, -3),
                ZIndex = (Window.ZIndex or 1) + 1,
                Parent = Window
            })
            if BottomGlow then
                local grad = Instance.new("UIGradient")
                grad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromHSV(0.55, 1, 1)),
                    ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.05, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromHSV(0.75, 1, 1))
                })
                grad.Rotation = 0
                grad.Parent = BottomGlow
            end
        end)

        pcall(function()
            local baseTrans = Window.BackgroundTransparency
            local allText = {}
            for _, d in ipairs(Window:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    table.insert(allText, {d, d.TextTransparency})
                    d.TextTransparency = 1
                end
            end
            Window.BackgroundTransparency = 1
            local t = TweenService:Create(Window, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {BackgroundTransparency = baseTrans})
            t:Play()
            spawn(function()
                wait(0.15)
                for _, pair in ipairs(allText) do
                    local d, origT = pair[1], pair[2]
                    TweenService:Create(d, TweenInfo.new(0.5, Enum.EasingStyle.Sine), {TextTransparency = origT}):Play()
                    wait(0.011)
                end
            end)
        end)

        pcall(function() GL_SpawnParticles(ScreenGui) end)
        pcall(function() GL_Parallax(Window) end)
        pcall(function() GL_RainbowLoop() end)
    end

    for _, Descendant in ipairs(Window:GetDescendants()) do
        if GL_STATES.GradientCache[Descendant] then continue end
        local ok, Trans = pcall(function() return Descendant.BackgroundTransparency end)
        if not ok or not Trans then continue end
        if Descendant:FindFirstChildWhichIsA("UIGradient", true) then GL_STATES.GradientCache[Descendant] = true; continue end
        if Trans < 0.98 and Descendant:IsA("GuiObject") then
            pcall(function()
                local baseColor = Descendant.BackgroundColor3
                local darker = Library:GetDarkerColor(baseColor)
                local mid = lerpColor(baseColor, darker, 0.5)
                local Gradient = Instance.new("UIGradient")
                Gradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, baseColor),
                    ColorSequenceKeypoint.new(0.5, mid),
                    ColorSequenceKeypoint.new(1, darker)
                })
                Gradient.Rotation = 85
                Gradient.Parent = Descendant
                GL_STATES.GradientCache[Descendant] = true
            end)
        end
    end

    for _, Descendant in ipairs(Window:GetDescendants()) do
        if (Descendant:IsA("TextLabel") or Descendant:IsA("TextButton") or Descendant:IsA("TextBox")) then
            pcall(function() Descendant.TextStrokeTransparency = 0.35 end)
            pcall(function() Descendant.TextStrokeColor3 = Color3.fromRGB(0, 0, 0) end)
        end
    end

    for _, Descendant in ipairs(Window:GetDescendants()) do
        if GL_STATES.CornerCache[Descendant] then continue end
        if Descendant:IsA("GuiObject") then
            pcall(function()
                local alreadyCorner = Descendant:FindFirstChildWhichIsA("UICorner", true)
                if not alreadyCorner then
                    local isTopWindow = Descendant == Window
                    local UICorner = Instance.new("UICorner")
                    UICorner.CornerRadius = isTopWindow and UDim.new(0, 16) or UDim.new(0, 10)
                    UICorner.Parent = Descendant
                end
                GL_STATES.CornerCache[Descendant] = true
            end)
        end
    end

    for _, Descendant in ipairs(Window:GetDescendants()) do
        if GL_STATES.StrokeCache[Descendant] then continue end
        if not Descendant:IsA("GuiObject") then
            GL_STATES.StrokeCache[Descendant] = true
            continue
        end
        local existingStroke = Descendant:FindFirstChildWhichIsA("UIStroke", true)
        if existingStroke then
            GL_STATES.StrokeCache[Descendant] = true
            continue
        end

        pcall(function()
            local Stroke = Instance.new("UIStroke")
            Stroke.Color = Library.OutlineColor
            Stroke.Thickness = 1
            Stroke.Transparency = 0.6
            Stroke.LineJoinMode = Enum.LineJoinMode.Round
            Stroke.Parent = Descendant

            local isInteractive = false
            local cur = Descendant
            for lev = 1, 4 do
                if not cur then break end
                local n = cur.Name or ""
                if (n:find("Toggle") or n:find("Button") or n:find("Slider") or n:find("Dropdown") or n:find("Picker") or n:find("Input") or n:find("Color") or n:find("Box")) then
                    isInteractive = true
                    break
                end
                cur = cur.Parent
            end

            local Data = {
                Stroke = Stroke,
                IsInteractive = isInteractive,
                Hovered = false,
                Offset = math.random()
            }
            GL_STATES.StrokeCache[Descendant] = true
            GL_STATES.GlowCache[Descendant] = Data

            if isInteractive then
                local baseSet = pcall(function()
                    Descendant:SetAttribute("GL_BaseTextSize", Descendant:IsA("TextLabel") and Descendant.TextSize or nil)
                    return true
                end)
                local ok1, Enter = pcall(function() return Descendant.MouseEnter end)
                local ok2, Leave = pcall(function() return Descendant.MouseLeave end)
                if ok1 and typeof(Enter) == "RBXScriptSignal" then
                    Enter:Connect(function()
                        Data.Hovered = true
                        pcall(function()
                            if Descendant:IsA("GuiObject") then
                                if not GL_STATES.HoverTweens[Descendant] then
                                    GL_STATES.HoverTweens[Descendant] = {
                                        BaseSize = Descendant.Size,
                                        BasePos = Descendant.Position,
                                        Hovered = true
                                    }
                                else
                                    GL_STATES.HoverTweens[Descendant].Hovered = true
                                end
                            end
                            if (Descendant:IsA("TextLabel") or Descendant:IsA("TextButton") or Descendant:IsA("TextBox")) then
                                local baseSz = Descendant:GetAttribute("GL_BaseTextSize") or Descendant.TextSize or 16
                                TweenService:Create(Descendant, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {TextSize = baseSz + 1}):Play()
                            end
                        end)
                    end)
                end
                if ok2 and typeof(Leave) == "RBXScriptSignal" then
                    Leave:Connect(function()
                        Data.Hovered = false
                        pcall(function()
                            local t = GL_STATES.HoverTweens[Descendant]
                            if t then t.Hovered = false end
                            if (Descendant:IsA("TextLabel") or Descendant:IsA("TextButton") or Descendant:IsA("TextBox")) then
                                local orig = Descendant:GetAttribute("GL_BaseTextSize") or 16
                                TweenService:Create(Descendant, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {TextSize = orig}):Play()
                            end
                        end)
                    end)
                end
            end
        end)
    end

    GL_STATES.Applied = true
end

getgenv().RefreshSilentAimUI = GODLIKE_ApplyVisualUpgrade

spawn(function()
    local tries = 0
    while not Library.ScreenGui and tries < 40 do
        wait(0.1)
        tries = tries + 1
    end
    wait(0.15)
    GODLIKE_ApplyVisualUpgrade()
    wait(0.4)
    GODLIKE_ApplyVisualUpgrade()
    wait(0.6)
    GODLIKE_ApplyVisualUpgrade()
end)

-- // Services
local UserInputService = U or game:GetService("UserInputService")

-- // Config
local Configuration = {
    -- // The ones under this you may change - if you are a normal user
    Enabled = true,
    Method = "FindPartOnRay",
    FocusMode = false, -- // Stays locked on to that player only. If true then uses the silent aim keybind, if an input type is entered, then that is used
    ToggleBind = false, -- // true = Toggle, false = Hold (to enable)
    Keybind = Enum.UserInputType.MouseButton2, -- // You can also have Enum.KeyCode.E, etc.

    -- // Do not change anything below here - if you are not a normal user
    CurrentlyFocused = nil,

    MethodResolve = {
        -- // __namecall methods
        raycast = {
            Real = "Raycast",
            Metamethod = "__namecall",
            Aliases = {"raycast"}
        },
        findpartonray = {
            Real = "FindPartOnRay",
            Metamethod = "__namecall",
            Aliases = {"findPartOnRay"}
        },
        findpartonraywithwhitelist = {
            Real = "FindPartOnRayWithWhitelist",
            Metamethod = "__namecall",
            Aliases = {"findPartOnRayWithWhitelist"}
        },
        findpartonraywithignorelist = {
            Real = "FindPartOnRayWithIgnoreList",
            Metamethod = "__namecall",
            Aliases = {"findPartOnRayWithIgnoreList"}
        },

        -- // __index methods
        target = {
            Real = "Target",
            Metamethod = "__index",
            Aliases = {"target"}
        },
        hit = {
            Real = "Hit",
            Metamethod = "__index",
            Aliases = {"hit"}
        },
        x = {
            Real = "X",
            Metamethod = "__index",
            Aliases = {"x"}
        },
        y = {
            Real = "Y",
            Metamethod = "__index",
            Aliases = {"y"}
        },
        unitray = {
            Real = "UnitRay",
            Metamethod = "__index",
            Aliases = {"unitray"}
        }
    },

    ExpectedArguments = {
        FindPartOnRayWithIgnoreList = {
            ArgCountRequired = 3,
            Args = {
                "Instance", "Ray", "table", "boolean", "boolean"
            }
        },
        FindPartOnRayWithWhitelist = {
            ArgCountRequired = 3,
            Args = {
                "Instance", "Ray", "table", "boolean"
            }
        },
        FindPartOnRay = {
            ArgCountRequired = 2,
            Args = {
                "Instance", "Ray", "Instance", "boolean", "boolean"
            }
        },
        Raycast = {
            ArgCountRequired = 3,
            Args = {
                "Instance", "Vector3", "Vector3", "RaycastParams"
            }
        }
    }
}
local IsToggled = false
Aiming.SilentAim = Configuration

-- // Functions
local function CalculateDirection(Origin, Destination, Length)
    return (Destination - Origin).Unit * Length
end

-- // Validate arguments passed through namecall
local function ValidateArguments(Args, Method)
    -- // Get Type Information from Method
    local TypeInformation = Configuration.ExpectedArguments[Method]
    if (not TypeInformation) then
        return false
    end

    if (#Args < TypeInformation.ArgCountRequired) then
        return false
    end

    -- // Make new table for successful matches
    local Matches = 0

    -- // Go through every argument passed
    for ArgumentPosition, Argument in ipairs(Args) do
        -- // Check if argument type is a certain type
        if (typeof(Argument) == TypeInformation.Args[ArgumentPosition]) then
            Matches = Matches + 1
        end
    end

    -- // Get information
    local ExpectedValid = #Args
    local GotValid = Matches

    -- // Return whether or not arguments are valid
    return ExpectedValid == GotValid
end

-- // Additional checks you can add yourself, e.g. upvalue checks
function Configuration.AdditionalCheck(_metamethod, _method, _callingscript, ...)
    return true
end

-- // Checks if a certain method is enabled
local stringsplit = string.split
local stringlower = string.lower
local tablefind = table.find
local function IsMethodEnabled(Method, Given, PossibleMethods)
    -- // Split it all up
    PossibleMethods = PossibleMethods or stringsplit(Configuration.Method, ",")
    Given = Given or Method

    -- // Vars
    local LoweredMethod = stringlower(Method)
    local MethodData = Configuration.MethodResolve[LoweredMethod]
    if (not MethodData) then
        return false, nil
    end

    -- //
    local Matches = LoweredMethod == stringlower(Given)
    local RealMethod = MethodData.Real
    local Found = tablefind(PossibleMethods, RealMethod)

    -- // Return
    return (Matches and Found), RealMethod
end

-- // Allows you to easily toggle multiple methods on and off
function Configuration.ToggleMethod(Method, State)
    -- // Vars
    local EnabledMethods = stringsplit(Configuration.Method, ",")
    local FoundI = tablefind(EnabledMethods, Method)

    -- //
    if (State) then
        if (not FoundI) then
            table.insert(EnabledMethods, Method)
        end
    else
        if (FoundI) then
            table.remove(EnabledMethods, FoundI)
        end
    end

    -- // Set
    Configuration.Method = table.concat(EnabledMethods, ",")
end

-- // Modify the position/cframe, add prediction yourself (use Aiming.Selected)
function Configuration.ModifyCFrame(OnScreen)
    return OnScreen and AimingSelected.Position or AimingSelected.Part.CFrame
end

-- // Focuses a player
local Backup = {table.unpack(AimingSettingsIgnoredPlayers)}
function Configuration.FocusPlayer(Player)
    table.insert(AimingSettingsIgnoredPlayers, Player)
    AimingSettingsIgnoredWhitelistMode.Players = true
end

-- // Unfocuses a player
function Configuration.Unfocus(Player)
    -- // Find it within ignored, and remove if found
    local PlayerI = tablefind(AimingSettingsIgnoredPlayers, Player)
    if (PlayerI) then
        table.remove(AimingSettingsIgnoredPlayers, PlayerI)
    end

    -- // Disable whitelist mode
    AimingSettingsIgnoredWhitelistMode.Players = false
end

-- // Unfocuses everything
function Configuration.UnfocusAll(Replacement)
    Replacement = Replacement or Backup
    AimingSettingsIgnored.Players = Replacement
    AimingSettingsIgnoredWhitelistMode.Players = false
end

-- //
function Configuration.FocusHandler()
    if (Configuration.CurrentlyFocused) then
        Configuration.Unfocus(Configuration.CurrentlyFocused)
        Configuration.CurrentlyFocused = nil
        return
    end

    if (AimingChecks.IsAvailable()) then
        Configuration.FocusPlayer(AimingSelected.Instance)
        Configuration.CurrentlyFocused = AimingSelected.Instance
    end
end

-- // For the toggle and stuff
local function CheckInput(Input, Expected)
    local InputType = Expected.EnumType == Enum.KeyCode and "KeyCode" or "UserInputType"
    return Input[InputType] == Expected
end

UserInputService.InputBegan:Connect(function(Input, GameProcessedEvent)
    -- // Make sure is not processed
    if (GameProcessedEvent) then
        return
    end

    -- // Check if matches bind
    local FocusMode = Configuration.FocusMode
    if (CheckInput(Input, Configuration.Keybind)) then
        if (Configuration.ToggleBind) then
            IsToggled = not IsToggled
        else
            IsToggled = true
        end

        if (FocusMode == true) then
            Configuration.FocusHandler()
        end
    end

    -- // FocusMode check
    if (typeof(FocusMode) == "EnumItem" and CheckInput(Input, FocusMode)) then
        Configuration.FocusHandler()
    end
end)
UserInputService.InputEnded:Connect(function(Input, GameProcessedEvent)
    -- // Make sure is not processed
    if (GameProcessedEvent) then
        return
    end

    -- // Check if matches bind
    if (CheckInput(Input, Configuration.Keybind) and not Configuration.ToggleBind) then
        IsToggled = false
    end
end)

-- // Hooks
local __index
__index = hookmetamethod(game, "__index", function(t, k)
    -- // Vars
    local callingscript = getcallingscript()

    -- // Make sure everything is in order
    if (t:IsA("Mouse") and not checkcaller() and IsToggled and Configuration.Enabled and AimingChecks.IsAvailable()) then
        -- // Vars
        local MethodEnabled, RealMethod = IsMethodEnabled(k)

        -- // Make sure everything is in order 2
        if (not MethodEnabled or not Configuration.AdditionalCheck("__index", nil, callingscript, t, RealMethod)) then
            return __index(t, k)
        end

        -- // Target
        if (RealMethod == "Target") then
            return AimingSelected.Part
        end

        -- // Hit
        if (RealMethod == "Hit") then
            return Configuration.ModifyCFrame(false)
        end

        -- // X/Y
        if (RealMethod == "X" or RealMethod == "Y") then
            return Configuration.ModifyCFrame(true)[k]
        end

        -- // UnitRay
        if (RealMethod == "UnitRay") then
            local Origin = __index(t, k).Origin
            local Direction = CalculateDirection(Origin, Configuration.ModifyCFrame(false).Position, 1000)
            return Ray.new(Origin, Direction)
        end
    end

    -- // Return
    return __index(t, k)
end)

local __namecall
__namecall = hookmetamethod(game, "__namecall", function(...)
    -- // Vars
    local args = {...}
    local self = args[1]
    local method = getnamecallmethod()
    local callingscript = getcallingscript()

    -- // Make sure everything is in order
    if (self == workspace and not checkcaller() and IsToggled and Configuration.Enabled and AimingChecks.IsAvailable()) then
        -- // Vars
        local MethodEnabled, RealMethod = IsMethodEnabled(method)

        -- // Make sure all is in order 2
        if (not MethodEnabled or not ValidateArguments(args, RealMethod) or not Configuration.AdditionalCheck("__namecall", RealMethod, callingscript, ...)) then
            return __namecall(...)
        end

        -- // Raycast
        if (RealMethod == "Raycast") then
            -- // Modify args
            args[3] = CalculateDirection(args[2], Configuration.ModifyCFrame(false).Position, 1000)

            -- // Return
            return __namecall(unpack(args))
        end

        -- // The rest pretty much, modify args
        local Origin = args[2].Origin
        local Direction = CalculateDirection(Origin, AimingSelected.Part.Position, 1000)
        args[2] = Ray.new(Origin, Direction)

        -- // Return
        return __namecall(unpack(args))
    end

    -- //
    return __namecall(...)
end)


-- // GUI
local SilentAimGroupBox = AimingTab:AddLeftTabbox("Silent Aim")
local MainTab = SilentAimGroupBox:AddTab("Main")
local MethodsTab = SilentAimGroupBox:AddTab("Methods")

MainTab:AddToggle("SilentAimEnabled", {
    Text = "Enabled",
    Default = Configuration.Enabled,
    Tooltip = "Toggle the Silent Aim on and off",
    Callback = function(Value)
        Configuration.Enabled = Value
    end
}):AddKeyPicker("SilentAimEnabledKey", {
    Default = Configuration.Keybind,
    SyncToggleState = false,
    Mode = Configuration.ToggleBind and "Toggle" or "Hold",
    Text = "Silent Aim",
    NoUI = false,
    ChangedCallback = function(Key)
        Configuration.Keybind = Key
    end
})
MainTab:AddToggle("SilentAimEnabledToggle", {
    Text = "Toggle Mode",
    Default = Configuration.ToggleBind,
    Tooltip = "When disabled, it is hold to activate.",
    Callback = function(Value)
        Configuration.ToggleBind = Value

        Options.SilentAimEnabledKey.Mode = Value and "Toggle" or "Hold"
        Options.SilentAimEnabledKey:Update()
    end
})

MainTab:AddToggle("SilentAimFocusMode", {
    Text = "Focus Mode",
    Default = Configuration.FocusMode,
    Tooltip = "Only targets the currently targeted player",
    Callback = function(Value)
        Configuration.FocusMode = Value
    end
}):AddKeyPicker("SilentAimFocusModeKey", {
    Default = Configuration.Keybind,
    SyncToggleState = false,
    Text = "Focus Mode",
    NoUI = false,
    ChangedCallback = function(Key)
        Configuration.FocusMode = Key
    end
})

-- // Adding each method
local Methods = {}
for _, method in pairs(Configuration.MethodResolve) do
    table.insert(Methods, method.Real)
end

-- //
local function GetDictKeys(Dictionary)
    local Keys = {}
    for key, _ in pairs(Dictionary) do
        table.insert(Keys, key)
    end
    return Keys
end
MethodsTab:AddDropdown("SilentAimMethods", {
    Values = Methods,
    Default = stringsplit(Configuration.Method, ","),
    Multi = true,
    Text = "Methods",
    Tooltip = "The possible silent aim methods to enable",
    Callback = function(Value)
        Configuration.Method = table.concat(GetDictKeys(Value), ",")
    end
})

Library.KeybindFrame.Visible = true

task.spawn(function()
    task.wait(0.35)
    if (getgenv().RefreshSilentAimUI) then
        getgenv().RefreshSilentAimUI()
    end
end)
