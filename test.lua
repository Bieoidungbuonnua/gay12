-- obf key
-- Key System Lua Script
-- Compatible with most Roblox exploits (Synapse X, ScriptWare, KRNL, etc.)

-- ==================== CONFIGURATION ====================
local Config = {
    API_URL = "http://localhost:8000/api/validate",
    API_KEY = "DOGCRACKER",
    KEY_LENGTH = 70,
    
    -- Messages (customize these)
    Messages = {
        InvalidKey = "❌ Invalid key!",
        KeyBlacklisted = "🚫 Your key is blacklisted! Contact admin.",
        KeyExpired = "⏰ Your key has expired!",
        HWIDMismatch = "💻 Hardware ID mismatch!",
        HWIDRequired = "🔒 HWID is required for this key!",
        MaxUsesReached = "🔚 Maximum uses reached!",
        APIError = "🌐 API connection failed!",
        Success = "✅ Key validated successfully!",
        Welcome = "Welcome to Premium Script!"
    },
    
    -- Features based on plan
    Features = {
        basic = {"ESP", "Aimbot"},
        premium = {"ESP", "Aimbot", "AutoFarm", "Fly"},
        vip = {"ESP", "Aimbot", "AutoFarm", "Fly", "GodMode", "Speed"},
        ultimate = {"ESP", "Aimbot", "AutoFarm", "Fly", "GodMode", "Speed", "Noclip", "Teleport"}
    },
    
    -- UI Configuration
    UI = {
        Title = "🔑 Key System v1.0",
        Color = Color3.fromRGB(0, 170, 255),
        Position = UDim2.new(0.5, -150, 0.5, -100)
    }
}

-- ==================== HWID GENERATION ====================
local HWIDFunctions = {
    -- Method 1: Hardware-based (more secure)
    GetHardwareID = function()
        if syn and syn.crypt then
            -- Synapse X
            local hardware = syn.crypt.hash("md5", tostring(os.time()) .. tostring(game:GetService("RbxAnalyticsService"):GetClientId()))
            return hardware
        elseif identifyexecutor then
            -- Other exploits with identifyexecutor
            local data = tostring(identifyexecutor()) .. tostring(game.Players.LocalPlayer.UserId)
            local hash = ""
            for i = 1, #data do
                hash = hash .. string.format("%02x", string.byte(data, i))
            end
            return hash
        else
            -- Fallback method
            local identifiers = {
                game:GetService("RbxAnalyticsService"):GetClientId(),
                game.Players.LocalPlayer.UserId,
                os.time()
            }
            local combined = table.concat(identifiers, "-")
            local hash = ""
            for i = 1, #combined do
                hash = hash .. string.format("%02x", string.byte(combined, i))
            end
            return string.sub(hash, 1, 32)
        end
    end,
    
    -- Method 2: Simple HWID (less secure but compatible)
    GetSimpleHWID = function()
        local identifiers = {
            game:GetService("RbxAnalyticsService"):GetClientId(),
            game.Players.LocalPlayer.UserId
        }
        return game:GetService("HttpService"):GenerateGUID(false)
    end
}

local HWID = HWIDFunctions.GetHardwareID()
if not HWID or HWID == "" then
    HWID = HWIDFunctions.GetSimpleHWID()
end

print("[KEY SYSTEM] HWID Generated:", HWID)

-- ==================== HTTP REQUEST FUNCTION ====================
local function HTTPRequest(url, method, headers, body)
    local success, result = pcall(function()
        if syn and syn.request then
            -- Synapse X
            local response = syn.request({
                Url = url,
                Method = method,
                Headers = headers or {},
                Body = body
            })
            return response.Body, response.Success, response.StatusCode
        elseif request then
            -- Other exploits (KRNL, ScriptWare)
            local response = request({
                Url = url,
                Method = method,
                Headers = headers or {},
                Body = body
            })
            return response.Body, response.Success, response.StatusCode
        else
            -- Standard HttpService (may be blocked)
            local http = game:GetService("HttpService")
            if method == "GET" then
                return http:GetAsync(url, true), true, 200
            end
        end
    end)
    
    if success then
        return result
    else
        return nil, false, 0
    end
end

-- ==================== KEY VALIDATION FUNCTION ====================
local function ValidateKey(key)
    if #key ~= Config.KEY_LENGTH then
        return false, Config.Messages.InvalidKey
    end
    
    -- Build API URL with parameters
    local url = Config.API_URL .. "?key=" .. key .. "&hwid=" .. HWID .. "&apikey=" .. Config.API_KEY
    print("[KEY SYSTEM] Validating key...")
    print("[KEY SYSTEM] URL:", url)
    
    -- Make API request
    local body, success, status = HTTPRequest(url, "GET")
    
    if not success or status ~= 200 then
        print("[KEY SYSTEM] API Error:", status)
        return false, Config.Messages.APIError
    end
    
    -- Parse JSON response
    local response
    pcall(function()
        response = game:GetService("HttpService"):JSONDecode(body)
    end)
    
    if not response then
        return false, Config.Messages.APIError
    end
    
    print("[KEY SYSTEM] Response:", body)
    
    if response.valid then
        -- Key is valid
        return true, {
            message = Config.Messages.Success,
            plan = response.plan,
            features = Config.Features[response.plan] or Config.Features.basic,
            days_left = response.days_left,
            username = response.username,
            uses = response.uses,
            max_uses = response.max_uses
        }
    else
        -- Key validation failed
        local errorMessage = response.message or Config.Messages.InvalidKey
        
        -- Map error codes to messages
        local errorMap = {
            ["HWID_MISMATCH"] = Config.Messages.HWIDMismatch,
            ["KEY_BLACKLISTED"] = Config.Messages.KeyBlacklisted,
            ["KEY_EXPIRED"] = Config.Messages.KeyExpired,
            ["HWID_REQUIRED"] = Config.Messages.HWIDRequired,
            ["MAX_USES_REACHED"] = Config.Messages.MaxUsesReached
        }
        
        if response.error_code and errorMap[response.error_code] then
            errorMessage = errorMap[response.error_code]
        end
        
        return false, errorMessage
    end
end

-- ==================== UI CREATION ====================
local function CreateUI()
    -- Create main screen GUI
    local Player = game.Players.LocalPlayer
    local PlayerGui = Player:WaitForChild("PlayerGui")
    
    -- Clear existing UI
    for _, gui in pairs(PlayerGui:GetChildren()) do
        if gui.Name == "KeySystemUI" then
            gui:Destroy()
        end
    end
    
    -- Create ScreenGui
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "KeySystemUI"
    ScreenGui.Parent = PlayerGui
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    -- Main Frame
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Size = UDim2.new(0, 400, 0, 300)
    MainFrame.Position = Config.UI.Position
    MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    MainFrame.BorderSizePixel = 0
    MainFrame.Parent = ScreenGui
    
    local UICorner = Instance.new("UICorner")
    UICorner.CornerRadius = UDim.new(0, 8)
    UICorner.Parent = MainFrame
    
    -- Title
    local Title = Instance.new("TextLabel")
    Title.Name = "Title"
    Title.Text = Config.UI.Title
    Title.Size = UDim2.new(1, 0, 0, 50)
    Title.Position = UDim2.new(0, 0, 0, 0)
    Title.BackgroundColor3 = Config.UI.Color
    Title.TextColor3 = Color3.fromRGB(255, 255, 255)
    Title.Font = Enum.Font.GothamBold
    Title.TextSize = 20
    Title.Parent = MainFrame
    
    local TitleCorner = Instance.new("UICorner")
    TitleCorner.CornerRadius = UDim.new(0, 8)
    TitleCorner.Parent = Title
    
    -- Key Input
    local KeyBox = Instance.new("TextBox")
    KeyBox.Name = "KeyBox"
    KeyBox.PlaceholderText = "Enter your 70-character key here..."
    KeyBox.Size = UDim2.new(0.8, 0, 0, 40)
    KeyBox.Position = UDim2.new(0.1, 0, 0.2, 0)
    KeyBox.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    KeyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    KeyBox.Font = Enum.Font.Gotham
    KeyBox.TextSize = 16
    KeyBox.ClearTextOnFocus = false
    KeyBox.Parent = MainFrame
    
    local KeyBoxCorner = Instance.new("UICorner")
    KeyBoxCorner.CornerRadius = UDim.new(0, 4)
    KeyBoxCorner.Parent = KeyBox
    
    -- Submit Button
    local SubmitButton = Instance.new("TextButton")
    SubmitButton.Name = "SubmitButton"
    SubmitButton.Text = "🔑 ACTIVATE KEY"
    SubmitButton.Size = UDim2.new(0.8, 0, 0, 45)
    SubmitButton.Position = UDim2.new(0.1, 0, 0.4, 0)
    SubmitButton.BackgroundColor3 = Config.UI.Color
    SubmitButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    SubmitButton.Font = Enum.Font.GothamBold
    SubmitButton.TextSize = 18
    SubmitButton.Parent = MainFrame
    
    local SubmitCorner = Instance.new("UICorner")
    SubmitCorner.CornerRadius = UDim.new(0, 4)
    SubmitCorner.Parent = SubmitButton
    
    -- Status Label
    local StatusLabel = Instance.new("TextLabel")
    StatusLabel.Name = "StatusLabel"
    StatusLabel.Text = "Enter your key to activate premium features"
    StatusLabel.Size = UDim2.new(0.8, 0, 0, 30)
    StatusLabel.Position = UDim2.new(0.1, 0, 0.65, 0)
    StatusLabel.BackgroundTransparency = 1
    StatusLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
    StatusLabel.Font = Enum.Font.Gotham
    StatusLabel.TextSize = 14
    StatusLabel.TextWrapped = true
    StatusLabel.Parent = MainFrame
    
    -- Features List
    local FeaturesLabel = Instance.new("TextLabel")
    FeaturesLabel.Name = "FeaturesLabel"
    FeaturesLabel.Text = "Premium Features: ESP, Aimbot, AutoFarm, Fly, GodMode"
    FeaturesLabel.Size = UDim2.new(0.8, 0, 0, 40)
    FeaturesLabel.Position = UDim2.new(0.1, 0, 0.8, 0)
    FeaturesLabel.BackgroundTransparency = 1
    FeaturesLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
    FeaturesLabel.Font = Enum.Font.Gotham
    FeaturesLabel.TextSize = 12
    FeaturesLabel.TextWrapped = true
    FeaturesLabel.Visible = false
    FeaturesLabel.Parent = MainFrame
    
    -- Close Button (for success screen)
    local CloseButton = Instance.new("TextButton")
    CloseButton.Name = "CloseButton"
    CloseButton.Text = "❌ CLOSE"
    CloseButton.Size = UDim2.new(0.3, 0, 0, 35)
    CloseButton.Position = UDim2.new(0.35, 0, 0.9, 0)
    CloseButton.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    CloseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    CloseButton.Font = Enum.Font.GothamBold
    CloseButton.TextSize = 14
    CloseButton.Visible = false
    CloseButton.Parent = MainFrame
    
    local CloseCorner = Instance.new("UICorner")
    CloseCorner.CornerRadius = UDim.new(0, 4)
    CloseCorner.Parent = CloseButton
    
    return ScreenGui, KeyBox, SubmitButton, StatusLabel, FeaturesLabel, CloseButton
end

-- ==================== MAIN EXECUTION ====================
local function Main()
    -- Create UI
    local ScreenGui, KeyBox, SubmitButton, StatusLabel, FeaturesLabel, CloseButton = CreateUI()
    
    -- Submit button click event
    SubmitButton.MouseButton1Click:Connect(function()
        local key = KeyBox.Text:gsub("%s+", "")  -- Remove whitespace
        
        if #key == 0 then
            StatusLabel.Text = "⚠️ Please enter a key"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 255, 0)
            return
        end
        
        if #key ~= Config.KEY_LENGTH then
            StatusLabel.Text = "⚠️ Key must be 70 characters"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
            return
        end
        
        -- Disable button during validation
        SubmitButton.Text = "VALIDATING..."
        SubmitButton.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
        
        -- Validate key
        local isValid, result = ValidateKey(key)
        
        if isValid then
            -- Key is valid
            StatusLabel.Text = "✅ " .. result.message
            StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
            
            -- Show features
            FeaturesLabel.Text = "🎮 Features: " .. table.concat(result.features, ", ")
            FeaturesLabel.Visible = true
            
            -- Change button to "SUCCESS"
            SubmitButton.Text = "🎉 SUCCESS!"
            SubmitButton.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
            SubmitButton.Visible = false
            
            -- Show close button
            CloseButton.Visible = true
            
            -- Load premium features
            LoadPremiumFeatures(result.features)
            
        else
            -- Key is invalid
            StatusLabel.Text = result
            StatusLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
            
            -- Reset button
            SubmitButton.Text = "🔑 ACTIVATE KEY"
            SubmitButton.BackgroundColor3 = Config.UI.Color
        end
    end)
    
    -- Close button click event
    CloseButton.MouseButton1Click:Connect(function()
        ScreenGui:Destroy()
    end)
    
    -- Key input validation
    KeyBox:GetPropertyChangedSignal("Text"):Connect(function()
        local text = KeyBox.Text
        if #text > Config.KEY_LENGTH then
            KeyBox.Text = string.sub(text, 1, Config.KEY_LENGTH)
        end
    end)
end

-- ==================== PREMIUM FEATURES LOADER ====================
function LoadPremiumFeatures(features)
    print("[PREMIUM] Loading features...")
    
    for _, feature in ipairs(features) do
        print("[PREMIUM] Enabling: " .. feature)
        
        if feature == "ESP" then
            LoadESP()
        elseif feature == "Aimbot" then
            LoadAimbot()
        elseif feature == "AutoFarm" then
            LoadAutoFarm()
        elseif feature == "Fly" then
            LoadFly()
        elseif feature == "GodMode" then
            LoadGodMode()
        elseif feature == "Speed" then
            LoadSpeed()
        elseif feature == "Noclip" then
            LoadNoclip()
        elseif feature == "Teleport" then
            LoadTeleport()
        end
    end
    
    -- Show welcome message
    game.StarterGui:SetCore("SendNotification", {
        Title = "Premium Activated",
        Text = Config.Messages.Welcome,
        Icon = "rbxassetid://4483345998",
        Duration = 5
    })
end

-- ==================== FEATURE IMPLEMENTATIONS ====================
-- Note: These are placeholder functions. You'll need to implement actual features.

function LoadESP()
    -- ESP implementation
    print("[FEATURE] ESP loaded")
    -- Your ESP code here
end

function LoadAimbot()
    -- Aimbot implementation
    print("[FEATURE] Aimbot loaded")
    -- Your aimbot code here
end

function LoadAutoFarm()
    -- AutoFarm implementation
    print("[FEATURE] AutoFarm loaded")
    -- Your autofarm code here
end

function LoadFly()
    -- Fly implementation
    print("[FEATURE] Fly loaded")
    -- Your fly code here
end

function LoadGodMode()
    -- GodMode implementation
    print("[FEATURE] GodMode loaded")
    -- Your godmode code here
end

function LoadSpeed()
    -- Speed implementation
    print("[FEATURE] Speed loaded")
    -- Your speed code here
end

function LoadNoclip()
    -- Noclip implementation
    print("[FEATURE] Noclip loaded")
    -- Your noclip code here
end

function LoadTeleport()
    -- Teleport implementation
    print("[FEATURE] Teleport loaded")
    -- Your teleport code here
end

-- ==================== EXECUTION ====================
-- Protect from re-execution
if _G.KeySystemLoaded then
    game.StarterGui:SetCore("SendNotification", {
        Title = "Key System",
        Text = "Script is already running!",
        Icon = "rbxassetid://4483345998",
        Duration = 3
    })
    return
end

_G.KeySystemLoaded = true

-- Run main function with error handling
local success, err = pcall(Main)
if not success then
    warn("[KEY SYSTEM ERROR]: " .. err)
    game.StarterGui:SetCore("SendNotification", {
        Title = "Key System Error",
        Text = "Failed to load UI: " .. err,
        Icon = "rbxassetid://4483345998",
        Duration = 5
    })
end

print("[KEY SYSTEM] Script loaded successfully!")
-- script
print("hello world!")
