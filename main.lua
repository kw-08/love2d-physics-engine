local Body = require('Utility.Body')
local Vector2 = require('Utility.Vector2')
local Manifold = require('Utility.Manifold')

local t = os.clock()
local bodies = {}

_G.DrawAABB = true
_G.DrawCollisions = true
_G.DrawCentroids = true
_G.PauseCoreLoop = false

table.insert(bodies, Body.fromVertices({
	Vector2.new(0, 0),
	Vector2.new(256, 0),
	Vector2.new(256, 40),
}, Vector2.new(640 - 90, 20), true))
table.insert(bodies, Body.fromVertices({
	Vector2.new(0, 0),
	Vector2.new(256, 0),
	Vector2.new(0, 40),
}, Vector2.new(640 + 90, 20), true))
table.insert(bodies, Body.fromRadius(20, Vector2.new(640, 100), true))

local GREEN = {0, 255, 0}
local RED = {255, 0, 0}

math.randomseed(os.time())
local function random(x, y)
	return math.random() * (y - x) + x
end

local currentStack = 0
local function drawLabel(text, color)
	love.graphics.print({color, text}, 0, currentStack, 0, 2, 2)
	currentStack = currentStack + 30
end

local function drawSetting(name, key, bool)
	drawLabel(string.format('%s (%s): %s', name, key, bool and 'On' or 'Off'), bool and GREEN or RED)
end

local function step(dt)
	local possiblePairs = {}
	local manifolds = {}

	-- 1. Integrate forces to all bodies and destroy if under map
	for i, body in pairs(bodies) do
		if body.Shape.AABB[2][2] < 0 then
			table.remove(bodies, i)
			goto continue
		end
		body:IntegrateForces(dt)
		::continue::
	end

	-- 2. Find all possible pairs of collisions (broad phase)
	for i = 1, #bodies do
		local body = bodies[i]
		for j = i + 1, #bodies do
			local otherBody = bodies[j]
			if body.Shape:PossibleCollision(otherBody.Shape) then
				table.insert(possiblePairs, {body, otherBody})
			end
		end
	end

	-- 3. Actually find and resolve collisions (narrow phase)
	for i, pair in pairs(possiblePairs) do
		local collisionInfo = pair[1].Shape:IsCollidingWith(pair[2].Shape, pair[1].Velocity - pair[2].Velocity)
		if not collisionInfo then goto continue end
		table.insert(manifolds, Manifold.new(pair[1], pair[2], collisionInfo))
		::continue::
	end

	-- 4. Resolve collisions using manifolds
	for i, manifold in pairs(manifolds) do
		manifold:Resolve()
	end

	-- 5. Integrate velocities
	for i, body in pairs(bodies) do
		body:IntegrateVelocities(dt)
	end
end

local currentCircleSize = 10

function love.draw()
	drawSetting('AABB Boxes', 'Q', _G.DrawAABB)
	drawSetting('Collisions', 'W', _G.DrawCollisions)
	drawSetting('Centroids and Directional Indicators', 'E', _G.DrawCentroids)
	drawSetting('Pause Core Loop', 'R', _G.PauseCoreLoop)
	drawLabel('Hold to draw circle', {255, 255, 255})
	drawLabel('Right click to draw polygon', {255, 255, 255})
	currentStack = 0

	if love.mouse.isDown(1) then
		currentCircleSize = math.min(currentCircleSize + 2, 100)
		love.graphics.circle('line', love.mouse.getX(), love.mouse.getY(), currentCircleSize)
	end

	-- convert origin to bottom left instead of top left
    love.graphics.push()
    love.graphics.translate(0, love.graphics.getHeight())
    love.graphics.scale(1, -1)

	if not _G.PauseCoreLoop then
		step(0.05)
	end

	for i, body in pairs(bodies) do
		body:Draw()
	end
	love.graphics.pop()
end

function love.load()
	love.graphics.setLineStyle("rough")
end

function love.keypressed(key)
    if key == 'escape' then
       love.event.quit()
	elseif key == 'space' then
		local target = bodies[3]
		local center = target.Shape.Position + target.Shape.Centroid
		target:ApplyImpulse(Vector2.new(500, 0), center + target.Shape:GetSupportPoint(Vector2.new(-1, -1)))
	elseif key == 'q' then
		_G.DrawAABB = not _G.DrawAABB
	elseif key == 'w' then
		_G.DrawCollisions = not _G.DrawCollisions
	elseif key == 'e' then
		_G.DrawCentroids = not _G.DrawCentroids
	elseif key == 'r' then
		_G.PauseCoreLoop = not _G.PauseCoreLoop
    end
end

function love.mousepressed(x, y, button)
	if button ~= 2 then return end
	-- generate random convex polygon

	-- generate random square or circle
	local square = math.random(1, 2) == 1
	local randomPoints = {}

	if square then
		local width = random(50, 100)
		local height = random(50, 100)
		for i = 1, math.random(3, 10) do
			table.insert(randomPoints, Vector2.new(math.random(-width, width), math.random(-height, height)))
		end
	else
		local radius = random(50, 100)
		for i = 1, math.random(3, 10) do
			local angle = math.random() * math.pi * 2
			local r = math.random(0, radius)
			table.insert(randomPoints, r * Vector2.new(math.cos(angle), math.sin(angle)))
		end
	end

	-- calculate convex hull by gift wrapping
	local hullPoints = {}
	local l = 1
	local n = #randomPoints

	for i = 2, n do
		if randomPoints[i].X < randomPoints[l].X then
			l = i
		end
	end

	local q
	local p = l

	repeat
		table.insert(hullPoints, randomPoints[p])

		q = (p % n) + 1
		local pointP = randomPoints[p]
		local pointQ = randomPoints[q]

		for i = 1, n do
			if i ~= p and (pointQ - pointP):Cross(randomPoints[i] - pointP) < 0 then
				q = i
				pointQ = randomPoints[q]
			end
		end

		p = q
	until p == l

	local body = Body.fromVertices(hullPoints, Vector2.new(x, love.graphics.getHeight() - y), false)
	table.insert(bodies, body)
end

function love.mousereleased(x, y, button)
	if button == 1 then
		local body = Body.fromRadius(currentCircleSize, Vector2.new(x, love.graphics.getHeight() - y), false)
		body.Restitution = math.random()
		table.insert(bodies, body)
		currentCircleSize = 10
	end
end