local Vector2 = require('Utility.Vector2')
local Shape = require('Utility.Shape')

local Body = {}
Body.__index = Body
Body.__ClassName = 'Body'

-- Returns a new physical Body given a Shape
function Body.new(shape, anchored)
	local self = {}

	self.Shape = shape
	self.Density = 0.01
	self.Mass = anchored and math.huge or self.Density * self.Shape.Area
	self.InverseMass = 1 / self.Mass
	self.Restitution = 0.2
	self.MomentOfInertia = anchored and math.huge or shape:GetMomentOfInertia(self.Density)

	self.Velocity = Vector2.zero
	self.AngularVelocity = 0

	setmetatable(self, Body)
	return self
end

-- Returns a new physical Body given vertices
function Body.fromVertices(vertices, position, anchored)
	return Body.new(Shape.fromVertices(vertices, position), anchored)
end

-- Returns a new physical Body given a radius
function Body.fromRadius(radius, position, anchored)
	return Body.new(Shape.fromRadius(radius, position), anchored)
end

-- Renders the Body
function Body.Draw(self)
	self.Shape:Draw(self)
end

-- Rotates the Body by theta radians
function Body.Rotate(self, theta)
	self.Shape:Rotate(theta)
end

-- Translates the Body by a Vector2 offset
function Body.Translate(self, offset)
	self.Shape:Translate(offset)
end

-- Integrate forces to the Body given a delta time
function Body.IntegrateForces(self, dt)
	if self.Mass == math.huge then return end

	-- acceleration = forces / mass (forces = linearvelocity + gravity)
	self.Velocity = self.Velocity + Vector2.new(0, -20) * dt
end

-- Integrates velocities to the Body given a delta time
function Body.IntegrateVelocities(self, dt)
	self:Translate(self.Velocity * dt)
	self:Rotate(self.AngularVelocity * dt)
end

-- Applies an impulse to the Body given an impulse vector and the location of contact
function Body.ApplyImpulse(self, impulseVector, contactVector)
	self.Velocity = self.Velocity + impulseVector * self.InverseMass -- linear translation
	self.AngularVelocity = self.AngularVelocity + contactVector:Cross(impulseVector) / self.MomentOfInertia -- angular translation
end

return Body