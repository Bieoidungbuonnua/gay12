-- obf key
-- ==================== CONFIG - THAY ĐỔI Ở ĐÂY ====================
local Config = {
    API_URL = "http://localhost:3000/validate",  -- URL API server
    API_KEY = "DOGCRACKER_SECRET_KEY",            -- API Key (phải khớp với server)
    PRODUCT_ID = "MY_PRODUCT_001",               -- Mã sản phẩm của bạn
    
    -- Các message hiển thị khi lỗi
    ErrorMessages = {
        INVALID_KEY = "❌ Invalid key!",
        HWID_MISMATCH = "💻 Hardware ID mismatch!",
        KEY_EXPIRED = "⏰ Key has expired!",
        KEY_BLACKLISTED = "🚫 Key is blacklisted!",
        MAX_USES = "🔚 Maximum uses reached!",
        API_ERROR = "🌐 API connection failed!"
    }
}

-- ==================== HWID SYSTEM ====================
local HWID = {}

-- Phương pháp chính để lấy HWID ổn định
HWID.Get = function()
    local hwid_cache = "hwid_storage"
    
    -- Thử đọc HWID từ cache trước
    if readfile and isfile and isfile(hwid_cache) then
        local cached = readfile(hwid_cache)
        if cached and #cached > 10 then
            return cached
        end
    end
    
    -- Tạo HWID mới dựa trên nhiều yếu tố
    local identifiers = {}
    
    -- 1. Client ID của Roblox
    pcall(function()
        table.insert(identifiers, game:GetService("RbxAnalyticsService"):GetClientId() or "unknown")
    end)
    
    -- 2. User ID
    pcall(function()
        table.insert(identifiers, tostring(game.Players.LocalPlayer.UserId))
    end)
    
    -- 3. Thời gian hệ thống
    table.insert(identifiers, tostring(os.time()))
    
    -- 4. Random seed
    table.insert(identifiers, tostring(math.random(1, 999999)))
    
    -- 5. Tên executor (nếu có)
    if identifyexecutor then
        table.insert(identifiers, identifyexecutor() or "unknown_exec")
    end
    
    -- Kết hợp và hash
    local combined = table.concat(identifiers, "|")
    local hash = ""
    
    -- Tạo hash đơn giản
    for i = 1, #combined do
        local byte = string.byte(combined, i)
        hash = hash .. string.format("%02x", byte)
    end
    
    -- Giới hạn độ dài
    local final_hwid = string.sub(hash, 1, 32)
    
    -- Lưu cache nếu có thể
    if writefile then
        pcall(function()
            writefile(hwid_cache, final_hwid)
        end)
    end
    
    return final_hwid
end

-- ==================== API REQUEST ====================
local function HttpRequest(url)
    local success, result = pcall(function()
        -- Synapse X
        if syn and syn.request then
            local response = syn.request({
                Url = url,
                Method = "GET",
                Headers = {}
            })
            return response.Body, response.Success
        end
        
        -- KRNL, Fluxus, và các executor khác
        if request then
            local response = request({
                Url = url,
                Method = "GET"
            })
            return response.Body, response.Success
        end
        
        -- Fallback: HttpService (có thể bị block)
        return game:HttpGet(url, true), true
    end)
    
    if success then
        return result
    end
    return nil, false
end

-- ==================== LICENSE VALIDATION ====================
local function ValidateLicense(key)
    -- 1. Lấy HWID
    local hwid = HWID.Get()
    
    -- 2. Tạo URL request
    local requestUrl = string.format("%s?key=%s&hwid=%s&product=%s&apikey=%s",
        Config.API_URL,
        key,
        hwid,
        Config.PRODUCT_ID,
        Config.API_KEY
    )
    
    print("[License] Validating... HWID:", hwid)
    print("[License] Request URL:", string.sub(requestUrl, 1, 100) .. "...")
    
    -- 3. Gửi request đến API
    local responseBody, success = HttpRequest(requestUrl)
    
    if not responseBody or not success then
        return false, Config.ErrorMessages.API_ERROR
    end
    
    -- 4. Parse JSON response
    local data
    pcall(function()
        data = game:GetService("HttpService"):JSONDecode(responseBody)
    end)
    
    if not data then
        return false, "Invalid server response"
    end
    
    -- 5. Kiểm tra kết quả
    if data.success and data.valid then
        -- THÀNH CÔNG: Trả về thông tin license
        return true, {
            plan = data.plan or "basic",
            expires = data.expires_at,
            features = data.features or {},
            message = data.message or "License activated!",
            raw = data -- Dữ liệu gốc từ server
        }
    else
        -- THẤT BẠI: Trả về message lỗi
        local errorMsg = data.message or Config.ErrorMessages.INVALID_KEY
        
        -- Map error code sang message đẹp hơn
        if data.message then
            if data.message:find("HWID") or data.message:find("hardware") then
                errorMsg = Config.ErrorMessages.HWID_MISMATCH
            elseif data.message:find("expired") then
                errorMsg = Config.ErrorMessages.KEY_EXPIRED
            elseif data.message:find("blacklist") then
                errorMsg = Config.ErrorMessages.KEY_BLACKLISTED
            elseif data.message:find("Maximum uses") then
                errorMsg = Config.ErrorMessages.MAX_USES
            end
        end
        
        return false, errorMsg
    end
end

-- ==================== KEY INPUT METHODS ====================

-- Phương pháp 1: Hardcoded key (sau khi obfuscate)
local function UseHardcodedKey()
    -- KEY CỦA BẠN - thay thế bằng key thật
    local userKey = "YOUR_70_CHARACTER_KEY_HERE"
    
    if #userKey < 10 then
        -- Nếu key chưa được thay thế, hiển thị UI nhập key
        return UseUIKeyInput()
    end
    
    return userKey
end

-- Phương pháp 2: Hiển thị UI nhập key
local function UseUIKeyInput()
    local player = game.Players.LocalPlayer
    local gui = player:WaitForChild("PlayerGui")
    
    -- Xóa UI cũ nếu có
    for _, v in pairs(gui:GetChildren()) do
        if v.Name == "KeySystemUI" then
            v:Destroy()
        end
    end
    
    -- Tạo ScreenGui
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "KeySystemUI"
    screenGui.Parent = gui
    
    -- Tạo Frame chính
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 400, 0, 250)
    mainFrame.Position = UDim2.new(0.5, -200, 0.5, -125)
    mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    mainFrame.BorderSizePixel = 0
    mainFrame.Parent = screenGui
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = mainFrame
    
    -- Title
    local title = Instance.new("TextLabel")
    title.Text = "🔑 ACTIVATE LICENSE"
    title.Size = UDim2.new(1, 0, 0, 50)
    title.BackgroundColor3 = Color3.fromRGB(0, 100, 200)
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.Parent = mainFrame
    
    -- Key Input Box
    local inputBox = Instance.new("TextBox")
    inputBox.PlaceholderText = "Enter your 70-character license key..."
    inputBox.Size = UDim2.new(0.85, 0, 0, 45)
    inputBox.Position = UDim2.new(0.075, 0, 0.3, 0)
    inputBox.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
    inputBox.TextColor3 = Color3.new(1, 1, 1)
    inputBox.Font = Enum.Font.Gotham
    inputBox.TextSize = 16
    inputBox.ClearTextOnFocus = false
    inputBox.Parent = mainFrame
    
    -- Activate Button
    local activateBtn = Instance.new("TextButton")
    activateBtn.Text = "ACTIVATE"
    activateBtn.Size = UDim2.new(0.85, 0, 0, 45)
    activateBtn.Position = UDim2.new(0.075, 0, 0.6, 0)
    activateBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 0)
    activateBtn.TextColor3 = Color3.new(1, 1, 1)
    activateBtn.Font = Enum.Font.GothamBold
    activateBtn.TextSize = 18
    activateBtn.Parent = mainFrame
    
    -- Status Label
    local statusLabel = Instance.new("TextLabel")
    statusLabel.Text = "Enter your license key to continue"
    statusLabel.Size = UDim2.new(0.85, 0, 0, 30)
    statusLabel.Position = UDim2.new(0.075, 0, 0.85, 0)
    statusLabel.BackgroundTransparency = 1
    statusLabel.TextColor3 = Color3.new(1, 1, 1)
    statusLabel.Font = Enum.Font.Gotham
    statusLabel.TextSize = 14
    statusLabel.TextWrapped = true
    statusLabel.Parent = mainFrame
    
    -- Biến để trả về key
    local userKey = nil
    local validationComplete = false
    
    -- Button click event
    activateBtn.MouseButton1Click:Connect(function()
        local key = inputBox.Text:gsub("%s+", "")
        
        if #key ~= 70 then
            statusLabel.Text = "❌ Key must be exactly 70 characters"
            statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            return
        end
        
        -- Disable UI
        activateBtn.Text = "VALIDATING..."
        activateBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
        
        -- Validate key
        local isValid, result = ValidateLicense(key)
        
        if isValid then
            -- Thành công
            statusLabel.Text = "✅ " .. result.message
            statusLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
            activateBtn.Text = "SUCCESS!"
            activateBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
            
            -- Lưu key và đánh dấu hoàn thành
            userKey = key
            validationComplete = true
            
            -- Đóng UI sau 2 giây
            wait(2)
            screenGui:Destroy()
            
            -- Chạy premium features
            LoadPremiumFeatures(result)
        else
            -- Thất bại
            statusLabel.Text = result
            statusLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
            activateBtn.Text = "ACTIVATE"
            activateBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 0)
        end
    end)
    
    -- Chờ cho đến khi validation hoàn thành
    while not validationComplete do
        wait(0.1)
    end
    
    return userKey
end

-- ==================== PREMIUM FEATURES LOADER ====================
local function LoadPremiumFeatures(licenseData)
    print("========================================")
    print("✅ LICENSE ACTIVATED SUCCESSFULLY!")
    print("📋 Plan: " .. licenseData.plan:upper())
    print("⏰ Features: " .. table.concat(licenseData.features, ", "))
    print("========================================")
    
    -- Thông báo cho người dùng
    game.StarterGui:SetCore("SendNotification", {
        Title = "Premium Activated",
        Text = "Welcome! Plan: " .. licenseData.plan:upper(),
        Icon = "rbxassetid://4483345998",
        Duration = 5
    })
    
    -- Tải tính năng dựa trên plan
    if licenseData.plan == "basic" then
        -- Load basic features
        -- loadstring(game:HttpGet("https://your-server.com/features/basic.lua"))()
        print("[Basic] Features loaded")
        
    elseif licenseData.plan == "premium" then
        -- Load premium features
        -- loadstring(game:HttpGet("https://your-server.com/features/premium.lua"))()
        print("[Premium] Features loaded")
        
    elseif licenseData.plan == "vip" then
        -- Load VIP features
        -- loadstring(game:HttpGet("https://your-server.com/features/vip.lua"))()
        print("[VIP] Features loaded")
    end
    
    -- Ví dụ: Toggle ESP
    -- Tạo ESP, Aimbot, etc.
    -- ... code tính năng của bạn ở đây ...
end

-- ==================== MAIN EXECUTION ====================
local function Main()
    print("========================================")
    print("🔑 KEY SYSTEM v1.0 - INITIALIZING")
    print("========================================")
    
    -- Phương pháp lấy key: chọn 1 trong 2
    local userKey = UseHardcodedKey()  -- Dùng key hardcoded
    -- local userKey = UseUIKeyInput()  -- Hoặc dùng UI nhập key
    
    if not userKey then
        warn("❌ No license key provided. Script terminated.")
        return
    end
    
    -- Validate key
    local isValid, result = ValidateLicense(userKey)
    
    if isValid then
        -- Thành công: Chạy premium features
        LoadPremiumFeatures(result)
    else
        -- Thất bại: Hiển thị lỗi và kết thúc
        warn("❌ LICENSE ERROR: " .. tostring(result))
        game:GetService("Players").LocalPlayer:Kick("License Error: " .. tostring(result))
    end
end

-- ==================== ANTI-TAMPER & SECURITY ====================
-- Các hàm này sẽ được obfuscate mạnh bằng Luraph

local function SecurityChecks()
    -- Kiểm tra môi trường thực thi
    if not (syn or fluxus or krnl or isexecutorclosure) then
        return false, "Invalid execution environment"
    end
    
    -- Chống debug đơn giản
    if getfenv and debug and debug.getinfo then
        local info = debug.getinfo(1, "S")
        if info and info.source and info.source:find("=%[string") then
            -- Script đang được load từ string (bình thường)
        else
            return false, "Tampering detected"
        end
    end
    
    return true
end

-- ==================== START SCRIPT ====================

-- Chạy security checks trước
local securityOk, securityError = SecurityChecks()
if not securityOk then
    warn("🔒 SECURITY ERROR: " .. tostring(securityError))
    game:GetService("Players").LocalPlayer:Kick("Security violation")
    return
end

-- Chạy script chính
local success, err = pcall(Main)
if not success then
    warn("⚠️ SCRIPT ERROR: " .. tostring(err))
end
-- script
print("hello world!")
