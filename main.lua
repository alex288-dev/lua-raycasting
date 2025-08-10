local map = require("map")
local json = require("dkjson") -- Change this line

local player = {
    x = 3,
    y = 3,
    angle = 0,
    fov = math.pi / 4,
    hp = 100,  
    ammo = 7   
}

local enemies = {}
local maniacTextures = {
    love.graphics.newImage("images/enemy1.png"),
    love.graphics.newImage("images/enemy2.png"),
    love.graphics.newImage("images/enemy3.png"),
    love.graphics.newImage("images/enemy4.png"),
    love.graphics.newImage("images/enemy5.png")  -- Add this line
}
local shooterTextures = {
    love.graphics.newImage("images/negr1.png"),
    love.graphics.newImage("images/negr2.png"),
    love.graphics.newImage("images/negr3.png"),
    love.graphics.newImage("images/negr4.png"),
    love.graphics.newImage("images/negr5.png")  -- Add this line
}
local bulletTexture = love.graphics.newImage("images/blow.png")
local maxHits = #maniacTextures
local spawnInterval = 7
local spawnTimer = 0

local screenWidth, screenHeight = love.graphics.getDimensions()
local numRays = 100
local maxDepth = 20
local stripWidth = screenWidth / numRays
local wallTexture
local weaponTexture
local weaponWidth = 1000
local weaponHeight = 500
local shotgunTexture
local isShotgunEquipped = false
local shotgunY = 0
local shotgunAnimationTimer = 0
local isShotgunAnimating = false
local shotgunShots = 2
local shotgunOffsetX = 0  -- Define shotgunOffsetX

local shootCooldown = false
local shootCooldownTimer = 0

local hpFont
local ammoFont

-- New variables for med kit
local medTexture
local showMed = false
local medTimer = 0
local healingFilter = {0, 255, 0, 0.13}  -- Green filter with 0.18/255 alpha

-- New variables for weapon animation
local weaponY = 0
local weaponAnimationTimer = 0
local isWeaponAnimating = false

-- New variables for enemy strafing
local enemyStrafeSpeed = 2
local enemyStrafeTime = 0.5 
local enemyStrafeTimer = 0

-- New variables for reloading
local isReloading = false
local reloadTimer = 0
local reloadTexture1
local reloadTexture2

-- New variables for enemy bullets
local bullets = {}
local bulletSpeed = 10

local gameState = "playing" -- New variable to track game state
local gameOverFont
local buttonFont

-- New variables for medkit management
local maxMedkits = 5
local currentMedkits = 5
local droppedMedkits = {}
local droppedMedTexture
local pickedMedTexture
local showPickedMed = false
local pickedMedTimer = 0

local isSlowdownActive = false
local slowdownTimer = 0
local slowdownDuration = 5
local slowdownFactor = 0.5

local specialTexture
local showSpecial = false
local specialTimer = 0
local specialDuration = 0.8

local maxSpecials = 3
local currentSpecials = 1
local droppedSpecials = {}
local droppedSpecialTexture
local specialDropChance = 0.3 -- 30% chance to drop a special item

local showPickedSpecial = false
local pickedSpecialTimer = 0

local gameState = "menu" -- Changed initial state to "menu"
local difficulty = "normal" -- Default difficulty
local dropChanceMultiplier = 1 -- Multiplier for item drop chances

-- New variables for damage filter
local damageFilter = {1, 0, 0, 0.3} -- Red filter with alpha set to 0.3
local damageFilterDuration = 0.2 -- Duration of the filter in seconds
local damageFilterTimer = 0 -- Timer for the filter

-- New variables for gal item
local galTexture
local hasGal = true
local showGal = false
local galTimer = 0
local galDuration = 5
local enemyRespawnTimer = 0
local enemyRespawnDuration = 5
local galBarWidth = 200
local galBarHeight = 20

-- Modify these variables near the top of the file
local hallucinationTimer = 0
local hallucinationDuration = 5  -- Increased to match galDuration
local isHallucinating = false
local shakeAmount = 10

-- New variables for survival time tracking
local survivalTime = 0
local recordTime = 0

-- New variables for QTE
local largeFont = love.graphics.newFont(36)  -- Increased font size
local qteActive = false
local qteKey = ""
local qteTimer = 0
local qteMaxTime = 1.9  -- Increased to give more time
local qteKeys = {"t", "y", "u"}

function love.load()
    love.mouse.setVisible(true)  -- Make the mouse visible by default
    smallFont = love.graphics.newFont(14)
    largeFont = love.graphics.newFont(24)
    love.mouse.setRelativeMode(true)
    wallTexture = love.graphics.newImage("images/wall.jpg")
    wallTexture:setWrap("repeat", "repeat")
    weaponTexture = love.graphics.newImage("images/weapon.png")
    shotgunTexture = love.graphics.newImage("images/shotgun.png")
    medTexture = love.graphics.newImage("images/med.png")
    droppedMedTexture = love.graphics.newImage("images/droppedmed.png")
    pickedMedTexture = love.graphics.newImage("images/pickedmed.png")
    reloadTexture1 = love.graphics.newImage("images/reload1.png")
    reloadTexture2 = love.graphics.newImage("images/reload2.png")
    specialTexture = love.graphics.newImage("images/heroine.png")
    droppedSpecialTexture = love.graphics.newImage("images/droppedheroine.png")
    galTexture = love.graphics.newImage("images/gal.png")
    spawnEnemy() -- Initial spawn
    hpFont = love.graphics.newFont(24)
    ammoFont = love.graphics.newFont(24)
    gameOverFont = love.graphics.newFont(72)
    buttonFont = love.graphics.newFont(36)
    menuFont = love.graphics.newFont(36)  -- Add this line
    difficultyFont = love.graphics.newFont(30)  -- Add this line as well
    
    -- Load the record time from db.json
    local file = io.open("db.json", "r")
    if file then
        local content = file:read("*all")
        file:close()
        
        if content and content ~= "" then
            local success, result = pcall(json.decode, content)
            if success and result then
                recordTime = result.recordTime or 0
            else
                print("Error decoding JSON:", result)
                recordTime = 0
            end
        else
            print("db.json is empty")
            recordTime = 0
        end
    else
        print("db.json not found")
        recordTime = 0
    end
    
    print("Record time loaded:", recordTime)
end

function endMedAnimation()
    showMed = false
    medTimer = 0
end

function switchWeapon()
    isShotgunEquipped = not isShotgunEquipped
    if isShotgunEquipped then
        isShotgunAnimating = true
        shotgunAnimationTimer = 0
    else
        isWeaponAnimating = true
        weaponAnimationTimer = 0
    end
end

function isPointVisible(x, y)
    local dx = x - player.x
    local dy = y - player.y
    local distance = math.sqrt(dx * dx + dy * dy)
    local angle = math.atan2(dy, dx)
    
    local rayX = player.x
    local rayY = player.y
    local stepSize = 0.1
    
    for i = 0, distance, stepSize do
        local testX = rayX + math.cos(angle) * i
        local testY = rayY + math.sin(angle) * i
        
        if map:isWall(math.floor(testX), math.floor(testY)) then
            return false
        end
    end
    
    return true
end

function drawButton(text, x, y, width, height)
    love.graphics.setColor(0.4, 0.4, 0.4)
    love.graphics.rectangle("fill", x, y, width, height)
    love.graphics.setColor(0.8, 0.8, 0.8)
    love.graphics.rectangle("line", x, y, width, height)
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(buttonFont)  -- Use buttonFont for buttons
    local textWidth = buttonFont:getWidth(text)
    local textHeight = buttonFont:getHeight()
    love.graphics.print(text, x + (width - textWidth) / 2, y + (height - textHeight) / 2)
end

function drawCheckbox(text, x, y, checked)
    love.graphics.setColor(1, 1, 1)
    love.graphics.rectangle("line", x, y, 30, 30)
    if checked then
        love.graphics.line(x + 5, y + 15, x + 12, y + 25, x + 25, y + 5)
    end
    love.graphics.print(text, x + 40, y + 5)
end

function drawDifficultyScreen()
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)
    
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(difficultyFont)  -- Use the new difficultyFont
    love.graphics.printf("Select Difficulty", 0, 100, screenWidth, "center")
    
    local checkboxY = screenHeight / 2 - 50
    drawCheckbox("Easy", screenWidth / 2 - 100, checkboxY, difficulty == "easy")
    
    checkboxY = screenHeight / 2
    drawCheckbox("Normal", screenWidth / 2 - 100, checkboxY, difficulty == "normal")
    
    checkboxY = screenHeight / 2 + 50
    drawCheckbox("Hard", screenWidth / 2 - 100, checkboxY, difficulty == "hard")
    
    drawButton("Back", screenWidth / 2 - 100, screenHeight - 100, 200, 60)
end

function setDifficulty(difficultyLevel)
    difficulty = difficultyLevel
    
    if difficulty == "easy" then
        dropChanceMultiplier = 1.5
        specialDropChance = 0.4
        -- Другие настройки для легкого уровня
    elseif difficulty == "normal" then
        dropChanceMultiplier = 1
        specialDropChance = 0.3
        -- Другие настройки для нормального уровня
    elseif difficulty == "hard" then
        dropChanceMultiplier = 0.5
        specialDropChance = 0.2
        -- Другие настройки для сложного уровня
    end
end

-- In the love.update function, modify the gal and hallucination logic
function love.update(dt)
    if gameState == "playing" then
        love.mouse.setVisible(false)  -- Hide the mouse during gameplay
        love.mouse.setRelativeMode(true)  -- Enable relative mode for FPS-style mouse look

        -- Update survival time
        survivalTime = survivalTime + dt

        local moveSpeed = 3 * dt
        local strafeSpeed = 2 * dt

        -- Player movement (only if QTE is not active)
        if not qteActive then
            if love.keyboard.isDown("w") then
                local newX = player.x + math.cos(player.angle) * moveSpeed
                local newY = player.y + math.sin(player.angle) * moveSpeed
                if not map:isWall(math.floor(newX), math.floor(newY)) then
                    player.x = newX
                    player.y = newY
                end
            end

            if love.keyboard.isDown("s") then
                local newX = player.x - math.cos(player.angle) * moveSpeed
                local newY = player.y - math.sin(player.angle) * moveSpeed
                if not map:isWall(math.floor(newX), math.floor(newY)) then
                    player.x = newX
                    player.y = newY
                end
            end

            -- Player strafing (left/right movement)
            if love.keyboard.isDown("a") then
                local strafeAngle = player.angle - math.pi / 2
                local newX = player.x + math.cos(strafeAngle) * strafeSpeed
                local newY = player.y + math.sin(strafeAngle) * strafeSpeed
                if not map:isWall(math.floor(newX), math.floor(newY)) then
                    player.x = newX
                    player.y = newY
                end
            end

            if love.keyboard.isDown("d") then
                local strafeAngle = player.angle + math.pi / 2
                local newX = player.x + math.cos(strafeAngle) * strafeSpeed
                local newY = player.y + math.sin(strafeAngle) * strafeSpeed
                if not map:isWall(math.floor(newX), math.floor(newY)) then
                    player.x = newX
                    player.y = newY
                end
            end
        end

        -- Spawning enemies
        spawnTimer = spawnTimer + dt
        if spawnTimer >= spawnInterval then
            spawnEnemy()
            spawnTimer = spawnTimer - spawnInterval
        end

        -- Handle shooting logic
        if love.mouse.isDown(1) and not shootCooldown and not isReloading then
            if isShotgunEquipped then
                if shotgunShots > 0 then
                    shootCooldown = true
                    isShotgunAnimating = true
                    shotgunAnimationTimer = 0
                    shotgunShots = shotgunShots - 1
                    for _, enemy in ipairs(enemies) do
                        if isAimOnEnemy(enemy) then
                            enemy.hits = maxHits
                            enemy.sprite = enemy.type == "maniac" and maniacTextures[5] or shooterTextures[5]  -- Change texture to "thrown away" state
                            enemy.throwAway = true  -- Add this line
                            enemy.throwAwayTimer = 2  -- Add this line
                            break
                        end
                    end
                end
            elseif player.ammo > 0 then
                player.ammo = player.ammo - 1
                shootCooldown = true
                isWeaponAnimating = true
                weaponAnimationTimer = 0
                for i, enemy in ipairs(enemies) do
                    if isAimOnEnemy(enemy) then
                        enemy.hits = enemy.hits + 1
                        if enemy.hits < maxHits then
                            enemy.sprite = enemy.type == "maniac" and maniacTextures[enemy.hits + 1] or shooterTextures[enemy.hits + 1]
                        else
                            table.remove(enemies, i)  -- Remove enemy if max hits reached
                        end
                        break
                    end
                end
            elseif player.ammo == 0 and not isReloading then
                isReloading = true
                reloadTimer = 0
            end
        end

        -- Check for enemies with specific textures and remove them
        for i = #enemies, 1, -1 do
            local enemy = enemies[i]
            if (enemy.sprite == maniacTextures[4] or enemy.sprite == shooterTextures[4]) and not isShotgunEquipped then
                table.remove(enemies, i)
            end
        end

        -- Auto-reload when ammo is 0
        if player.ammo == 0 and not isReloading then
            isReloading = true
            reloadTimer = 0
        end

        -- Handle special animation timer
        if showSpecial then
            specialTimer = specialTimer + dt
            if specialTimer >= specialDuration then
                showSpecial = false
                specialTimer = 0
            end
        end

        -- Handle slowdown timer
        if isSlowdownActive then
            slowdownTimer = slowdownTimer - dt
            if slowdownTimer <= 0 then
                isSlowdownActive = false
                slowdownTimer = 0
            end
        end

        -- Reset shoot cooldown
        if shootCooldown then
            shootCooldownTimer = shootCooldownTimer + dt
            if shootCooldownTimer >= 0.3 then -- 0.3 second cooldown
                shootCooldown = false
                shootCooldownTimer = 0
            end
        end

        -- Weapon animation
        if isWeaponAnimating then
            weaponAnimationTimer = weaponAnimationTimer + dt
            if weaponAnimationTimer < 0.1 then
                weaponY = 50 * (weaponAnimationTimer / 0.1)
            elseif weaponAnimationTimer < 0.2 then
                weaponY = 50 * (1 - (weaponAnimationTimer - 0.1) / 0.1)
            else
                weaponY = 0
                isWeaponAnimating = false
            end
        end

        if isShotgunAnimating then
            shotgunAnimationTimer = shotgunAnimationTimer + dt
            if shotgunAnimationTimer < 0.1 then
                shotgunY = 100 * (shotgunAnimationTimer / 0.1)
            elseif shotgunAnimationTimer < 0.2 then
                shotgunY = 100 * (1 - (shotgunAnimationTimer - 0.1) / 0.1)
            else
                shotgunY = 0
                isShotgunAnimating = false
            end
        end

        -- Update and manage enemies
        for i = #enemies, 1, -1 do
            updateEnemy(enemies[i], dt)
            if enemies[i].hits >= maxHits and not enemies[i].throwAway then  -- Add condition to check throwAway
                -- Determine if any item should drop
                local dropChance = love.math.random()
                
                if dropChance < 0.15 * dropChanceMultiplier then
                    if love.math.random() < specialDropChance then
                        table.insert(droppedSpecials, {x = enemies[i].x, y = enemies[i].y})
                    else
                        table.insert(droppedMedkits, {x = enemies[i].x, y = enemies[i].y})
                    end
                end
                
                table.remove(enemies, i)
            end
        end

        -- Update bullets
        for i = #bullets, 1, -1 do
            local bullet = bullets[i]
            local currentBulletSpeed = isSlowdownActive and bulletSpeed * slowdownFactor or bulletSpeed
            bullet.x = bullet.x + bullet.dx * currentBulletSpeed * dt
            bullet.y = bullet.y + bullet.dy * currentBulletSpeed * dt
            
            -- Check if bullet hit player
            local dx = player.x - bullet.x
            local dy = player.y - bullet.y
            local distance = math.sqrt(dx * dx + dy * dy)
            if distance < 0.5 then
                damageFilterTimer = damageFilterDuration -- Activate the filter
                player.hp = player.hp - 10
                table.remove(bullets, i)
            elseif map:isWall(math.floor(bullet.x), math.floor(bullet.y)) then
                table.remove(bullets, i)
            end
        end

        -- Check for nearby enemies and decrease player HP
        if not qteActive then
            checkEnemyProximity(dt)
        end

        -- Med kit logic
        if showMed then
            medTimer = medTimer + dt
            if medTimer >= 0.8 then
                endMedAnimation()
            end
        end

        -- Update damage filter timer
        if damageFilterTimer > 0 then
            damageFilterTimer = damageFilterTimer - dt
            if damageFilterTimer <= 0 then
                damageFilterTimer = 0
            end
        end

        -- Enemy strafing logic
        enemyStrafeTimer = enemyStrafeTimer + dt
        if enemyStrafeTimer >= enemyStrafeTime then
            enemyStrafeTimer = 0
            for _, enemy in ipairs(enemies) do
                if isAimOnEnemy(enemy) then
                    enemy.strafeDirection = love.math.random() < 0.5 and -1 or 1
                else
                    enemy.strafeDirection = 0
                end
            end
        end

        -- Reloading logic
        if isReloading then
            reloadTimer = reloadTimer + dt
            if reloadTimer >= 1 then
                isReloading = false
                reloadTimer = 0
                player.ammo = 7
            end
        end

        -- Check for medkit pickups
        checkMedkitPickups()
        checkSpecialPickups()

        -- Handle pickup animations
        if showPickedMed then
            pickedMedTimer = pickedMedTimer + dt
            if pickedMedTimer >= 1 then
                showPickedMed = false
            end
        end

        if showPickedSpecial then
            pickedSpecialTimer = pickedSpecialTimer + dt
            if pickedSpecialTimer >= 1 then
                showPickedSpecial = false
            end
        end

        -- Normalize player angle
        player.angle = normalizeAngle(player.angle)

        -- Check for game over
        if player.hp <= 0 then
            updateRecordTime() -- Add this line
            gameState = "gameOver"
            love.mouse.setRelativeMode(false)
        end

        -- Handle gal timer
        if showGal then
            galTimer = galTimer + dt
            if galTimer >= galDuration then
                showGal = false
                galTimer = 0
                enemies = {} -- Remove all enemies
                enemyRespawnTimer = enemyRespawnDuration
                isHallucinating = true
                hallucinationTimer = hallucinationDuration
            end
        end

        -- Handle enemy respawn timer
        if enemyRespawnTimer > 0 then
            enemyRespawnTimer = enemyRespawnTimer - dt
            if enemyRespawnTimer <= 0 then
                enemyRespawnTimer = 0
                spawnTimer = spawnInterval -- Immediately spawn an enemy when the timer ends
            end
        end

        -- Modify enemy spawning logic
        if enemyRespawnTimer <= 0 then
            spawnTimer = spawnTimer + dt
            if spawnTimer >= spawnInterval then
                spawnEnemy()
                spawnTimer = spawnTimer - spawnInterval
            end
        end

        -- Update hallucination timer
        if isHallucinating then
            hallucinationTimer = hallucinationTimer - dt
            if hallucinationTimer <= 0 then
                isHallucinating = false
            end
        end

        -- Update QTE
        if qteActive then
            qteTimer = qteTimer + dt
            if qteTimer >= qteMaxTime then
                -- Player failed the QTE
                player.hp = 0
                qteActive = false
            end
        end

    elseif gameState == "menu" or gameState == "difficulty" or gameState == "gameOver" or gameState == "controls" then
        love.mouse.setVisible(true)  -- Show the mouse in menu, difficulty, and game over screens
        love.mouse.setRelativeMode(false)  -- Disable relative mode
    end
end

function drawMenu()
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)
    
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(menuFont)
    love.graphics.printf("OTCHIM", 0, 100, screenWidth, "center")
    
    drawButton("Start", screenWidth / 2 - 100, screenHeight / 2 - 100, 200, 60)
    drawButton("Difficulty", screenWidth / 2 - 100, screenHeight / 2, 200, 60)
    drawButton("Controls", screenWidth / 2 - 100, screenHeight / 2 + 100, 200, 60)
end

-- In the love.draw function, keep the hallucination effect as is
function love.draw()
    if gameState == "playing" then
        -- Apply hallucination effect if active
        if isHallucinating then
            love.graphics.push()
            love.graphics.translate(
                love.math.random(-shakeAmount, shakeAmount),
                love.math.random(-shakeAmount, shakeAmount)
            )
        end

        -- Draw the 3D world
        for i = 0, numRays - 1 do
            local rayAngle = player.angle - player.fov / 2 + player.fov * i / numRays
            local distance, wallX = castRay(rayAngle)
            
            local wallHeight = screenHeight / (distance * math.cos(rayAngle - player.angle))
            local wallTop = (screenHeight - wallHeight) / 2
            
            local textureX = wallX * wallTexture:getWidth()
            local quad = love.graphics.newQuad(textureX, 0, 1, wallTexture:getHeight(), wallTexture:getDimensions())
            
            love.graphics.setColor(255 / (1 + distance * distance * 0.0001), 255 / (1 + distance * distance * 0.0001), 255 / (1 + distance * distance * 0.0001))
            love.graphics.draw(wallTexture, quad, i * stripWidth, wallTop, 0, stripWidth, wallHeight / wallTexture:getHeight())
        end

        drawMinimap()

        -- Draw enemies
        for _, enemy in ipairs(enemies) do
            if not isEnemyBehindWall(enemy) then
                drawEnemy(enemy)
            end
        end

        -- Draw bullets
        for _, bullet in ipairs(bullets) do
            drawBullet(bullet)
        end

        -- Draw dropped medkits
        for _, medkit in ipairs(droppedMedkits) do
            if isPointVisible(medkit.x, medkit.y) then
                drawSprite(medkit.x, medkit.y, droppedMedTexture)
            end
        end

        -- Draw dropped special items
        for _, special in ipairs(droppedSpecials) do
            if isPointVisible(special.x, special.y) then
                drawSprite(special.x, special.y, droppedSpecialTexture)
            end
        end

        -- Draw damage filter
        if damageFilterTimer > 0 then
            love.graphics.setColor(damageFilter)
            love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)
        end

        -- Draw weapon or special animation
        local weaponOffsetX = -100
        love.graphics.setColor(255, 255, 255)
        if showGal then
            local galScale = 0.5 -- Adjust this value to change the size of the gal texture
            local galWidth = galTexture:getWidth() * galScale
            local galHeight = galTexture:getHeight() * galScale
            love.graphics.draw(galTexture, 10, screenHeight - galHeight + 80, 0, galScale, galScale)
        elseif showSpecial then
            love.graphics.draw(specialTexture, screenWidth - weaponWidth - weaponOffsetX, screenHeight - weaponHeight, 0, weaponWidth / specialTexture:getWidth(), weaponHeight / specialTexture:getHeight())
        elseif isReloading then
            local reloadTexture = reloadTimer < 0.5 and reloadTexture1 or reloadTexture2
            love.graphics.draw(reloadTexture, screenWidth - weaponWidth - weaponOffsetX, screenHeight - weaponHeight + weaponY, 0, weaponWidth / reloadTexture:getWidth(), weaponHeight / reloadTexture:getHeight())
        elseif showPickedMed then
            love.graphics.draw(pickedMedTexture, screenWidth - weaponWidth - weaponOffsetX, screenHeight - weaponHeight, 0, weaponWidth / pickedMedTexture:getWidth(), weaponHeight / pickedMedTexture:getHeight())
        elseif showMed then
            love.graphics.draw(medTexture, screenWidth - weaponWidth - weaponOffsetX, screenHeight - weaponHeight, 0, weaponWidth / medTexture:getWidth(), weaponHeight / medTexture:getHeight())
            love.graphics.setColor(unpack(healingFilter))
            love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)
        else
            if isShotgunEquipped then
                love.graphics.draw(shotgunTexture, screenWidth - weaponWidth - weaponOffsetX + shotgunOffsetX, screenHeight - weaponHeight + shotgunY, 0, weaponWidth / shotgunTexture:getWidth(), weaponHeight / shotgunTexture:getHeight())
            else
                love.graphics.draw(weaponTexture, screenWidth - weaponWidth - weaponOffsetX, screenHeight - weaponHeight + weaponY, 0, weaponWidth / weaponTexture:getWidth(), weaponHeight / weaponTexture:getHeight())
            end
        end

        -- Draw aim (dot in center)
        love.graphics.setColor(255, 0, 0)
        love.graphics.circle("fill", screenWidth / 2, screenHeight / 2, 2)

        -- Draw UI elements
        love.graphics.setFont(smallFont)
        love.graphics.setColor(255, 255, 255)
        love.graphics.print("HP: " .. player.hp, screenWidth - 100, 10)
        love.graphics.print("Ammo: " .. player.ammo, screenWidth - 100, 30)
        love.graphics.print("Medkits: " .. currentMedkits, screenWidth - 100, 50)
        love.graphics.print("Specials: " .. currentSpecials, screenWidth - 100, 70)
        love.graphics.print("Gal: " .. (hasGal and "1" or "0"), screenWidth - 100, 90)

        -- Draw survival time and record time (moved below other info)
        love.graphics.print("Time: " .. string.format("%.2f", survivalTime), screenWidth - 100, 110)
        love.graphics.print("Record: " .. string.format("%.2f", recordTime), screenWidth - 100, 130)

        -- Draw slowdown indicator
        if isSlowdownActive then
            love.graphics.setColor(0, 0, 255, 128)
            love.graphics.rectangle("fill", screenWidth - 110, screenHeight - 40, (slowdownTimer / slowdownDuration) * 100, 30)
            love.graphics.setColor(255, 255, 255)
            love.graphics.print("Slowdown", screenWidth - 105, screenHeight - 35)
        end

        -- Draw gal respawn timer bar
        if enemyRespawnTimer > 0 then
            love.graphics.setColor(0, 0, 255, 128)
            love.graphics.rectangle("fill", (screenWidth - galBarWidth) / 2, 10, galBarWidth * (enemyRespawnTimer / enemyRespawnDuration), galBarHeight)
            love.graphics.setColor(255, 255, 255)
            love.graphics.rectangle("line", (screenWidth - galBarWidth) / 2, 10, galBarWidth, galBarHeight)
            love.graphics.print("Enemy Respawn", (screenWidth - galBarWidth) / 2, 35)
        end

        -- Draw QTE
        if qteActive then
            local centerX, centerY = screenWidth / 2, screenHeight / 2
            local circleRadius = 70  -- Increased radius for better visibility
            local barThickness = 10

            -- Draw dark background circle
            love.graphics.setColor(0, 0, 0, 0.7)
            love.graphics.circle("fill", centerX, centerY, circleRadius)

            -- Draw time bar (green ring)
            love.graphics.setColor(0, 1, 0)
            love.graphics.arc("fill", centerX, centerY, circleRadius, -math.pi/2, -math.pi/2 + (1 - qteTimer / qteMaxTime) * math.pi * 2, 100)
            love.graphics.setColor(0, 0, 0)
            love.graphics.circle("fill", centerX, centerY, circleRadius - barThickness)

            -- Draw key
            love.graphics.setColor(1, 1, 1)
            love.graphics.setFont(largeFont)
            love.graphics.printf(qteKey, centerX - 25, centerY - largeFont:getHeight()/2, 50, "center")
        end

        if isHallucinating then
            love.graphics.pop()
            
            -- Add a color overlay
            love.graphics.setColor(1, 0, 1, 0.2)  -- Purple tint
            love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)
            love.graphics.setColor(1, 1, 1, 1)  -- Reset color
        end

    elseif gameState == "menu" then
        drawMenu()
    elseif gameState == "difficulty" then
        drawDifficultyScreen()
    elseif gameState == "controls" then
        drawControlsScreen()
    elseif gameState == "gameOver" then
        drawGameOver()
    end
end

function love.mousemoved(_, _, dx)
    if gameState == "playing" then
        player.angle = player.angle + dx * 0.003
    end
end

-- Modify the love.keypressed function
function love.keypressed(key)
    if gameState == "playing" then
        if key == "3" then
            switchWeapon()
        end
        if key == "1" and player.hp < 100 and currentMedkits > 0 then
            player.hp = math.min(player.hp + 10, 100)
            currentMedkits = currentMedkits - 1
            
            -- Only start the med animation if we're not showing the pickup animation
            if not showPickedMed then
                showMed = true
                medTimer = 0
            end
        elseif key == "r" and player.ammo < 7 and not isReloading then
            isReloading = true
            reloadTimer = 0
         elseif key == "2" and not isSlowdownActive and currentSpecials > 0 then
            isSlowdownActive = true
            slowdownTimer = slowdownDuration
            showSpecial = true
            specialTimer = 0
            currentSpecials = currentSpecials - 1
        elseif key == "g" and hasGal and not showGal and enemyRespawnTimer <= 0 then
            showGal = true
            galTimer = galDuration - 0.7 
            hasGal = false -- Remove the gal item after use
        end

        if qteActive and key == qteKey then
            -- Player succeeded the QTE
            qteActive = false
        end
    end
end

-- Add this function to save the record time
function saveRecordTime()
    local data = {recordTime = recordTime}
    local success, encoded = pcall(json.encode, data)
    if success then
        local file = io.open("db.json", "w")
        if file then
            file:write(encoded)
            file:close()
            print("Record time saved:", recordTime)
        else
            print("Error: Unable to open db.json for writing")
        end
    else
        print("Error encoding JSON:", encoded)
    end
end

-- Call this function when updating the record time
function updateRecordTime()
    if survivalTime > recordTime then
        recordTime = survivalTime
        saveRecordTime()
    end
end
function updateRecordTime()
    if survivalTime > recordTime then
        recordTime = survivalTime
        saveRecordTime()
    end
end

function love.mousepressed(x, y, button, istouch, presses)
    if button == 1 then  -- Left mouse button
        if gameState == "menu" then
            if isPointInRect(x, y, screenWidth / 2 - 100, screenHeight / 2 - 100, 200, 60) then
                gameState = "playing"
            elseif isPointInRect(x, y, screenWidth / 2 - 100, screenHeight / 2, 200, 60) then
                gameState = "difficulty"
            elseif isPointInRect(x, y, screenWidth / 2 - 100, screenHeight / 2 + 100, 200, 60) then
                gameState = "controls"
            end
        elseif gameState == "difficulty" then
            local checkboxY = screenHeight / 2 - 50
            if isPointInRect(x, y, screenWidth / 2 - 100, checkboxY, 30, 30) then
                setDifficulty("easy")
            end
            checkboxY = screenHeight / 2
            if isPointInRect(x, y, screenWidth / 2 - 100, checkboxY, 30, 30) then
                setDifficulty("normal")
            end
            checkboxY = screenHeight / 2 + 50
            if isPointInRect(x, y, screenWidth / 2 - 100, checkboxY, 30, 30) then
                setDifficulty("hard")
            end
            if isPointInRect(x, y, screenWidth / 2 - 100, screenHeight - 100, 200, 60) then
                gameState = "menu"
            end
        elseif gameState == "controls" then  -- Add this block
            if isPointInRect(x, y, screenWidth / 2 - 100, screenHeight - 100, 200, 60) then
                gameState = "menu"
            end
        elseif gameState == "gameOver" then
            if isPointInRect(x, y, screenWidth / 2 - 100, screenHeight / 2 + 100, 200, 60) then
                -- Reset game and return to menu
                resetGame()
                gameState = "menu"
            end
        end
    end
end

-- Helper function to check if a point is inside a rectangle
function isPointInRect(px, py, rx, ry, rw, rh)
    return px >= rx and px <= rx + rw and py >= ry and py <= ry + rh
end

function drawGameOver()
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)
    
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(gameOverFont)
    love.graphics.printf("Game Over", 0, screenHeight / 2 - 150, screenWidth, "center")
    
    love.graphics.setFont(largeFont)
    love.graphics.printf("Time: " .. string.format("%.2f", survivalTime), 0, screenHeight / 2 - 50, screenWidth, "center")
    
    if survivalTime > recordTime then
        love.graphics.setColor(1, 1, 0) -- Yellow color for new record
        love.graphics.printf("New Record!", 0, screenHeight / 2, screenWidth, "center")
    else
        love.graphics.printf("Record: " .. string.format("%.2f", recordTime), 0, screenHeight / 2, screenWidth, "center")
    end
    
    love.graphics.setColor(1, 1, 1) -- Reset color to white
    drawButton("Menu", screenWidth / 2 - 100, screenHeight / 2 + 100, 200, 60)
end

function drawControlsScreen()
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)
    
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(menuFont)
    love.graphics.printf("Controls", 0, 100, screenWidth, "center")
    
    love.graphics.setFont(smallFont)
    love.graphics.printf("WASD - Move", 0, screenHeight / 2 - 100, screenWidth, "center")
    love.graphics.printf("Mouse - Look around", 0, screenHeight / 2 - 60, screenWidth, "center")
    love.graphics.printf("Left Click - Shoot", 0, screenHeight / 2 - 20, screenWidth, "center")
    love.graphics.printf("1 - Use Medkit", 0, screenHeight / 2 + 20, screenWidth, "center")
    love.graphics.printf("2 - Heroine", 0, screenHeight / 2 + 60, screenWidth, "center")
    love.graphics.printf("R - Reload", 0, screenHeight / 2 + 100, screenWidth, "center")
    
    drawButton("Back", screenWidth / 2 - 100, screenHeight - 100, 200, 60)
end

function resetGame()
    -- Reset player
    player = {
        x = 3,
        y = 3,
        angle = 0,
        fov = math.pi / 4,
        hp = 100,
        ammo = 7
    }

    -- Clear enemies
    enemies = {}

    -- Reset timers and counters
    spawnTimer = 0
    shootCooldown = false
    shootCooldownTimer = 0
    medTimer = 0
    weaponAnimationTimer = 0
    isWeaponAnimating = false
    enemyStrafeTimer = 0
    isReloading = false
    reloadTimer = 0

    -- Reset items
    currentMedkits = 5
    droppedMedkits = {}
    currentSpecials = 1
    droppedSpecials = {}

    -- Reset special effects
    isSlowdownActive = false
    slowdownTimer = 0
    showSpecial = false
    specialTimer = 0

    -- Reset pickup animations
    showPickedMed = false
    pickedMedTimer = 0
    showPickedSpecial = false
    pickedSpecialTimer = 0

    -- Clear bullets
    bullets = {}

    -- Reset game state
    gameState = "playing"

    -- Spawn initial enemy
    spawnEnemy()

    -- Reset gal-related variables
    hasGal = true
    showGal = false
    galTimer = 0
    enemyRespawnTimer = 0
end

function castRay(angle)
    local rayX = player.x
    local rayY = player.y
    local rayDirX = math.cos(angle)
    local rayDirY = math.sin(angle)
    local mapX = math.floor(rayX)
    local mapY = math.floor(rayY)
    local deltaDistX = math.abs(1 / rayDirX)
    local deltaDistY = math.abs(1 / rayDirY)
    local stepX, sideDistX
    local stepY, sideDistY

    if rayDirX < 0 then
        stepX = -1
        sideDistX = (rayX - mapX) * deltaDistX
    else
        stepX = 1
        sideDistX = (mapX + 1 - rayX) * deltaDistX
    end

    if rayDirY < 0 then
        stepY = -1
        sideDistY = (rayY - mapY) * deltaDistY
    else
        stepY = 1
        sideDistY = (mapY + 1 - rayY) * deltaDistY
    end

    local hit = false
    local side
    local distance = 0

    while not hit and distance < maxDepth do
        if sideDistX < sideDistY then
            sideDistX = sideDistX + deltaDistX
            mapX = mapX + stepX
            side = 0
        else
            sideDistY = sideDistY + deltaDistY
            mapY = mapY + stepY
            side = 1
        end

        if map:isWall(mapX, mapY) then
            hit = true
        end

        distance = distance + 1
    end

    if side == 0 then
        distance = (mapX - rayX + (1 - stepX) / 2) / rayDirX
    else
        distance = (mapY - rayY + (1 - stepY) / 2) / rayDirY
    end

    local wallX
    if side == 0 then
        wallX = rayY + distance * rayDirY
    else
        wallX = rayX + distance * rayDirX
    end
    wallX = wallX - math.floor(wallX)

    return distance, wallX
end

function drawMinimap()
    local minimapWidth = 100
    local minimapHeight = 100
    local blockSize = 10
    local playerSize = 4  -- Define the player size

    love.graphics.setColor(0, 0, 0, 128)
    love.graphics.rectangle("fill", 0, 0, minimapWidth, minimapHeight)

    for y = 1, #map do
        for x = 1, #map[y] do
            if map:isWall(x, y) then
                love.graphics.setColor(255, 255, 255)
                love.graphics.rectangle("fill", (x-1) * blockSize, (y-1) * blockSize, blockSize, blockSize)
            end
        end
    end

    love.graphics.setColor(255, 0, 0)
    love.graphics.circle("fill", player.x * blockSize, player.y * blockSize, playerSize)

    local dirX = math.cos(player.angle) * 2
    local dirY = math.sin(player.angle) * 2
    love.graphics.line(player.x * blockSize, player.y * blockSize, (player.x + dirX) * blockSize, (player.y + dirY) * blockSize)

    for _, enemy in ipairs(enemies) do
        if enemy.type == "maniac" then
            love.graphics.setColor(0, 255, 0)
        else
            love.graphics.setColor(255, 255, 0)
        end
        love.graphics.circle("fill", enemy.x * blockSize, enemy.y * blockSize, playerSize / 2)
    end

    for _, bullet in ipairs(bullets) do
        love.graphics.setColor(255, 0, 0)
        love.graphics.circle("fill", bullet.x * blockSize, bullet.y * blockSize, 2)
    end
end

function spawnEnemy()
    if enemyRespawnTimer > 0 then
        return -- Don't spawn enemies if the respawn timer is active
    end

    local x, y
    repeat
        x = math.random(1, #map[1])
        y = math.random(1, #map)
    until not map:isWall(x, y)

    local enemyType = math.random() < 0.5 and "maniac" or "shooter"
    local enemy = {
        x = x,
        y = y,
        speed = enemyType == "maniac" and 0.7 or 0.5,
        sprite = enemyType == "maniac" and maniacTextures[1] or shooterTextures[1],
        hits = 0,
        strafeDirection = 0,
        type = enemyType,
        shootTimer = 0,
        aimTimer = 0,
        isAimed = false,
        strafeSpeed = 4, -- Increased strafe speed for ultra-fast strafes
    }

    table.insert(enemies, enemy)
end

function updateEnemy(enemy, dt)
    local dx = player.x - enemy.x
    local dy = player.y - enemy.y
    local distance = math.sqrt(dx * dx + dy * dy)

    local moveSpeed = isSlowdownActive and enemy.speed * slowdownFactor or enemy.speed
    
    if distance > 0.5 then
        local newX = enemy.x + (dx / distance) * moveSpeed * dt
        local newY = enemy.y + (dy / distance) * moveSpeed * dt
        
        -- Check if the new position is not inside a wall
        if not map:isWall(math.floor(newX), math.floor(newY)) then
            enemy.x = newX
            enemy.y = newY
        else
            -- If the new position is inside a wall, try moving only horizontally or vertically
            if not map:isWall(math.floor(newX), math.floor(enemy.y)) then
                enemy.x = newX
            elseif not map:isWall(math.floor(enemy.x), math.floor(newY)) then
                enemy.y = newY
            end
        end
    end

    -- Check if the player is aiming at the enemy
    if isAimOnEnemy(enemy) then
        enemy.aimTimer = enemy.aimTimer + dt
        if enemy.aimTimer >= 1 and not enemy.isAimed then
            enemy.isAimed = true
            enemy.strafeDirection = love.math.random() < 0.5 and -1 or 1
        end
    else
        enemy.aimTimer = 0
        enemy.isAimed = false
    end

    -- Ultra-fast strafe if aimed for 1.5 seconds
    if enemy.isAimed then
        local strafeAngle = math.atan2(dy, dx) + math.pi / 2 * enemy.strafeDirection
        enemy.x = enemy.x + math.cos(strafeAngle) * enemy.strafeSpeed * dt
        enemy.y = enemy.y + math.sin(strafeAngle) * enemy.strafeSpeed * dt
    elseif enemy.strafeDirection ~= 0 then
        local strafeAngle = math.atan2(dy, dx) + math.pi / 2 * enemy.strafeDirection
        local strafeSpeed = moveSpeed * 0.8
        local newX = enemy.x + math.cos(strafeAngle) * strafeSpeed * dt
        local newY = enemy.y + math.sin(strafeAngle) * strafeSpeed * dt
        
        if not map:isWall(math.floor(newX), math.floor(newY)) then
            enemy.x = newX
            enemy.y = newY
        end
    end

    -- Shooting logic for shooter enemy
    if enemy.type == "shooter" then
        if enemy.shootTimer then
            enemy.shootTimer = enemy.shootTimer - dt
            if enemy.shootTimer <= 0 then
                enemy.shootTimer = enemy.shootInterval
                local bulletDx = dx / distance
                local bulletDy = dy / distance
                table.insert(bullets, {x = enemy.x, y = enemy.y, dx = bulletDx, dy = bulletDy})
            end
        else
            enemy.shootTimer = enemy.shootInterval or 2
        end
    end

    -- Handle throw away effect
    if enemy.throwAway then
        enemy.throwAwayTimer = enemy.throwAwayTimer - dt
        if enemy.throwAwayTimer <= 0 then
            enemy.throwAway = false
            enemy.hits = maxHits  -- Ensure the enemy is marked as dead
        else
            -- Apply throw away movement
            local throwAwaySpeed = 10  -- Adjust this value to control the throw away speed
            local throwAwayAngle = math.atan2(dy, dx)
            enemy.x = enemy.x - math.cos(throwAwayAngle) * throwAwaySpeed * dt
            enemy.y = enemy.y - math.sin(throwAwayAngle) * throwAwaySpeed * dt
        end
    end
end

function checkMedkitPickups()
    for i = #droppedMedkits, 1, -1 do
        local medkit = droppedMedkits[i]
        local dx = player.x - medkit.x
        local dy = player.y - medkit.y
        local distance = math.sqrt(dx * dx + dy * dy)
        if distance < 0.5 and isPointVisible(medkit.x, medkit.y) then
            currentMedkits = math.min(currentMedkits + 1, maxMedkits)
            table.remove(droppedMedkits, i)
            showPickedMed = true
            pickedMedTimer = 0
        end
    end
end

function checkSpecialPickups()
    for i = #droppedSpecials, 1, -1 do
        local special = droppedSpecials[i]
        local dx = player.x - special.x
        local dy = player.y - special.y
        local distance = math.sqrt(dx * dx + dy * dy)
        if distance < 0.5 and isPointVisible(special.x, special.y) then
            currentSpecials = math.min(currentSpecials + 1, maxSpecials)
            table.remove(droppedSpecials, i)
            showPickedSpecial = true
            pickedSpecialTimer = 0
        end
    end
end

function drawEnemy(enemy)
    local dx = enemy.x - player.x
    local dy = enemy.y - player.y
    local distance = math.sqrt(dx * dx + dy * dy)
    
    local spriteAngle = math.atan2(dy, dx) - player.angle
    spriteAngle = normalizeAngle(spriteAngle)
    
    local spriteScreenX = ((spriteAngle + player.fov / 2) / player.fov) * screenWidth
    local spriteHeight = screenHeight / distance
    local spriteWidth = spriteHeight * (enemy.sprite:getWidth() / enemy.sprite:getHeight())
    
    if spriteScreenX > -spriteWidth / 2 and spriteScreenX < screenWidth + spriteWidth / 2 then
        love.graphics.setColor(255 / (1 + distance * distance * 0.0001), 255 / (1 + distance * distance * 0.0001), 255 / (1 + distance * distance * 0.0001))
        love.graphics.draw(enemy.sprite, spriteScreenX - spriteWidth / 2, screenHeight / 2 - spriteHeight / 2, 0, spriteWidth / enemy.sprite:getWidth(), spriteHeight / enemy.sprite:getHeight())
    end
end

function drawBullet(bullet)
    local dx = bullet.x - player.x
    local dy = bullet.y - player.y
    local distance = math.sqrt(dx * dx + dy * dy)
    
    local bulletAngle = math.atan2(dy, dx) - player.angle
    bulletAngle = normalizeAngle(bulletAngle)
    
    local bulletScreenX = ((bulletAngle + player.fov / 2) / player.fov) * screenWidth
    local bulletHeight = screenHeight / distance
    local bulletWidth = bulletHeight * (bulletTexture:getWidth() / bulletTexture:getHeight())
    
    if bulletScreenX > -bulletWidth / 2 and bulletScreenX < screenWidth + bulletWidth / 2 then
        love.graphics.setColor(255 / (1 + distance * distance * 0.0001), 255 / (1 + distance * distance * 0.0001), 255 / (1 + distance * distance * 0.0001))
        love.graphics.draw(bulletTexture, bulletScreenX - bulletWidth / 2, screenHeight / 2 - bulletHeight / 2, 0, bulletWidth / bulletTexture:getWidth(), bulletHeight / bulletTexture:getHeight())
    end
end

function isAimOnEnemy(enemy)
    local dx = enemy.x - player.x
    local dy = enemy.y - player.y
    local distance = math.sqrt(dx * dx + dy * dy)
    
    local angleToEnemy = math.atan2(dy, dx)
    local angleDiff = normalizeAngle(angleToEnemy - player.angle)
    
    return math.abs(angleDiff) < player.fov / 2 and distance < 10 and not isEnemyBehindWall(enemy)
end

function isEnemyBehindWall(enemy)
    local dx = enemy.x - player.x
    local dy = enemy.y - player.y
    local distance = math.sqrt(dx * dx + dy * dy)
    local angle = math.atan2(dy, dx)
    
    local rayDistance, _ = castRay(angle)
    return rayDistance < distance
end

function checkEnemyProximity(dt)
    for _, enemy in ipairs(enemies) do
        local dx = player.x - enemy.x
        local dy = player.y - enemy.y
        local distance = math.sqrt(dx * dx + dy * dy)
        
        if distance < 1 and enemy.type == "maniac" then
            if not qteActive and love.math.random() < 0.02 then  -- Reduced chance to 1%
                -- Activate QTE
                qteActive = true
                qteTimer = 0
                qteKey = qteKeys[love.math.random(#qteKeys)]
            elseif not qteActive then
                player.hp = player.hp - 20 * dt
                damageFilterTimer = damageFilterDuration -- Activate the filter
            end
        end
    end
end

function normalizeAngle(angle)
    while angle < -math.pi do
        angle = angle + 2 * math.pi
    end
    while angle > math.pi do
        angle = angle - 2 * math.pi
    end
    return angle
end

function drawSprite(x, y, texture)
    local dx = x - player.x
    local dy = y - player.y
    local distance = math.sqrt(dx * dx + dy * dy)
    
    local spriteAngle = math.atan2(dy, dx) - player.angle
    spriteAngle = normalizeAngle(spriteAngle)
    
    local spriteScreenX = ((spriteAngle + player.fov / 2) / player.fov) * screenWidth
    local spriteHeight = screenHeight / distance
    local spriteWidth = spriteHeight * (texture:getWidth() / texture:getHeight())
    
    love.graphics.setColor(255, 255, 255)
    love.graphics.draw(texture, spriteScreenX - spriteWidth / 2, screenHeight / 2 - spriteHeight / 2, 0, spriteWidth / texture:getWidth(), spriteHeight / texture:getHeight())
end