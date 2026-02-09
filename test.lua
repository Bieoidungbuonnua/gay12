-- obf key
-- ==================== CONFIG ====================
local Config = {
    API_URL = "http://localhost:3000/validate",
    API_KEY = "DOGCRACKER_SECRET_KEY",
    PRODUCT_ID = "MY_PRODUCT_001"
}

-- ==================== SECURITY CHECK ====================
local function SecurityChecks()
    print("[Security] Checking execution environment...")
    
    -- Seliware detection (dựa trên log của bạn)
    if type(isexecutorclosure) == "function" then
        print("[Security] ✅ Seliware detected via isexecutorclosure")
        return true
    end
    
    -- Các executor khác
    if syn or fluxus or krnl then
        print("[Security] ✅ Executor detected via global variables")
        return true
    end
    
    -- Debug: Show all detected variables
    print("[Security] Available executor variables:")
    local execVars = {"syn", "fluxus", "krnl", "isexecutorclosure", "getgenv"}
    for _, var in ipairs(execVars) do
        if _G[var] ~= nil then
            print("  - " .. var .. ": " .. type(_G[var]))
        end
    end
    
    return false, "Security violation: Invalid execution environment"
end

-- ==================== HWID ====================
local function GetHWID()
    -- HWID đơn giản cho Seliware
    local identifiers = {}
    
    pcall(function()
        table.insert(identifiers, tostring(game:GetService("RbxAnalyticsService"):GetClientId()))
    end)
    
    pcall(function()
        table.insert(identifiers, tostring(game.Players.LocalPlayer.UserId))
    end)
    
    local combined = table.concat(identifiers, "-")
    return game:GetService("HttpService"):GenerateGUID(false)
end

-- ==================== VALIDATION ====================
local function ValidateKey(key)
    local hwid = GetHWID()
    local url = Config.API_URL .. "?key=" .. key .. "&hwid=" .. hwid .. 
                "&product=" .. Config.PRODUCT_ID .. "&apikey=" .. Config.API_KEY
    
    print("[License] HWID:", hwid)
    print("[License] Calling API...")
    
    local success, response = pcall(function()
        -- Seliware thường hỗ trợ request()
        if request then
            local resp = request({Url = url, Method = "GET"})
            return resp.Body, resp.Success
        else
            return game:HttpGet(url, true), true
        end
    end)
    
    if not success then
        return false, "Connection failed"
    end
    
    local data = game:GetService("HttpService"):JSONDecode(response)
    
    if data.valid then
        return true, {
            plan = data.plan or "basic",
            expires = data.expires_at,
            features = data.features or {},
            message = data.message or "Success"
        }
    else
        return false, data.message or "Invalid key"
    end
end

-- ==================== MAIN ====================
local function Main()
    print("🔑 KEY SYSTEM - SELIWARE EDITION")
    print("=================================")
    
    -- Chọn key input method
    local testKey = "YOUR_TEST_KEY_HERE"
    
    -- Hoặc dùng UI
    if #testKey < 10 then
        print("⚠️ Please add your test key to the script")
        return
    end
    
    print("🔑 Using key:", string.sub(testKey, 1, 20) .. "...")
    
    local isValid, result = ValidateKey(testKey)
    
    if isValid then
        print("✅ LICENSE VALID!")
        print("📦 Plan:", result.plan)
        print("⏰ Expires:", result.expires)
        print("🎮 Features:", table.concat(result.features, ", "))
        
        -- Load premium features here
        game.StarterGui:SetCore("SendNotification", {
            Title = "Premium Activated",
            Text = "Welcome! Plan: " .. result.plan:upper(),
            Icon = "rbxassetid://4483345998",
            Duration = 5
        })
    else
        print("❌ LICENSE ERROR:", result)
        game:GetService("Players").LocalPlayer:Kick("License Error: " .. result)
    end
end

-- ==================== EXECUTION ====================
-- Run security check
local securityOk, securityError = SecurityChecks()
if not securityOk then
    warn("[Security] " .. securityError)
    game:GetService("Players").LocalPlayer:Kick("Security violation")
    return
end

-- Run main script
local success, err = pcall(Main)
if not success then
    warn("[Error] " .. tostring(err))
end
-- script
print("hello world!")
