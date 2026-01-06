local Manifold = {}
Manifold.__index = Manifold
Manifold.__ClassName = 'Manifold'

Manifold.__tostring = function(a)
    return string.format('(%.02f, %.02f)', a.X, a.Y)
end

-- Returns a new Manifold with collision data between A and B
function Manifold.new(a, b, collisionInfo)
    local manifold = {}

    local direction = (b.Shape.Position - a.Shape.Position) * collisionInfo.Normal
    collisionInfo.Normal = direction < 0 and -collisionInfo.Normal or collisionInfo.Normal
    manifold.A = a
    manifold.B = b
    manifold.CollisionInfo = collisionInfo

    -- draw contact points and collision normal
    if _G.DrawCollisions then
        love.graphics.setColor(0, 255, 0)
        for i, contact in pairs(collisionInfo.ContactPoints) do
            local p = contact + collisionInfo.Normal * 10
            love.graphics.circle('line', contact.X, contact.Y, 5)
            love.graphics.line(contact.X, contact.Y, p.X, p.Y)
        end
        love.graphics.setColor(255, 255, 255)
    end

    setmetatable(manifold, Manifold)
    return manifold
end

-- Resolves collision by applying impulse and correction to both objects
function Manifold.Resolve(self)
    local a = self.A
    local b = self.B
    local collisionInfo = self.CollisionInfo

    local vA = a.Velocity
    local vB = b.Velocity
    local relVel = vB - vA

    local normal = collisionInfo.Normal
    local tangentVector = normal:Orthogonalize() --(relVel - relVel * normal * normal):Unit()
    local contacts = collisionInfo.ContactPoints

    local penetration = collisionInfo.Penetration
    local sumInverseMass = a.InverseMass + b.InverseMass

    for i = 1, #contacts do
        if relVel * normal > 0 then break end -- do not resolve if moving away from each other
        local contact = contacts[i]
        local rA = contact - a.Shape.Position
        local rB = contact - b.Shape.Position
        -- scalar crosses used for relative velocity at contact point, V' = V + w x r
        local relVel = relVel + rB:ScalarCross(b.AngularVelocity) - rA:ScalarCross(a.AngularVelocity)

        local jN = -(math.min(a.Restitution, b.Restitution) + 1) * (relVel * normal)
        jN = jN / (sumInverseMass + rA:Cross(normal) ^ 2 / a.MomentOfInertia + rB:Cross(normal) ^ 2 / b.MomentOfInertia)
        jN = jN / #contacts

        -- apply collision impulse
        local normalImpulse = normal * jN
        a:ApplyImpulse(-normalImpulse, rA)
        b:ApplyImpulse(normalImpulse, rB)

        local jT = -relVel * tangentVector
        jT = jT / (sumInverseMass + rA:Cross(tangentVector) ^ 2 / a.MomentOfInertia + rB:Cross(tangentVector) ^ 2 / b.MomentOfInertia)

        -- apply friction impulse
        local frictionImpulse = tangentVector * jT
        a:ApplyImpulse(-frictionImpulse, rA)
        b:ApplyImpulse(frictionImpulse, rB)
    end

    -- positional correction for sinking/objects stuck in each other
    local slop = 0.05
    local correctionPercentage = 0.75
    local correctionVector = math.max(penetration - slop, 0) / (sumInverseMass) * correctionPercentage * normal
    a.Shape.Position = a.Shape.Position - a.InverseMass * correctionVector
    b.Shape.Position = b.Shape.Position + b.InverseMass * correctionVector
end

return Manifold