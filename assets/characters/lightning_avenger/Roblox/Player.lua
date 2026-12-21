-- Client ModuleScript. Place Timeline under the same parent.
local data = require(script.Parent.Timeline)
local Player = {}
Player.__index = Player

local function draw(label, cell, left, x, y, angle)
    label.ImageRectSize = Vector2.new(left and -128 or 128, 128)
    label.ImageRectOffset = Vector2.new((cell%8 + (left and 1 or 0))*128, math.floor(cell/8)*128)
    label.Position = UDim2.fromScale((left and 128-x or x)/128,y/128)
    label.Rotation = left and -angle or angle
    label.Visible = true
end

function Player.new(root, bodyId, effectId)
    local self = setmetatable({layers={}, speed=1, left=false, generation=0},Player)
    for i=1,4 do
        local im = Instance.new("ImageLabel")
        im.Name = i==1 and "Body" or "Effect"..(i-1)
        im.Size = UDim2.fromScale(1,1)
        im.AnchorPoint = Vector2.new(.5,.5)
        im.BackgroundTransparency = 1
        im.ResampleMode = Enum.ResamplerMode.Pixelated
        im.Image = i==1 and bodyId or effectId
        im.ZIndex = root.ZIndex+i
        im.Parent = root
        self.layers[i] = im
    end
    self:Play("idle")
    self.tick = game:GetService("RunService").RenderStepped:Connect(function(dt) self:Step(dt) end)
    self.cleanup = root.Destroying:Connect(function() self:Destroy() end)
    return self
end

function Player:Play(name,onHit,onEnd)
    self.clip = assert(data.body[name],"Unknown animation "..name)
    self.generation += 1
    self.index,self.elapsed,self.clock = 1,0,0
    self.onHit,self.onEnd,self.done = onHit,onEnd,false
    self:Render()
end

function Player:Render()
    local c,i=self.clip,self.index
    draw(self.layers[1], c.start+i-1,self.left,64,64,0)
    local layer=2
    for _,ev in ipairs(c.events or {}) do
        if i>=ev.first and i<=ev.last then
            local z=data.effects[ev.effect]
            local time=self.clock
            for j=1,ev.first-1 do time-=c.frames[j].ms end
            local n=math.floor(time/z.ms)
            if z.loop then n=n%z.count end
            if n>=0 and n<z.count then
                local f=c.frames[z.loop and i or ev.first]
                local p=f[ev.pin] or ev.pin
                if ev.effect=="inferno" and self.target then p=self.target end
                draw(self.layers[layer],z.start+n,self.left,p[1],p[2],ev.pin=="blade" and f.angle or ev.angle)
                layer+=1
            end
        end
    end
    for j=layer,#self.layers do self.layers[j].Visible=false end
end

function Player:Step(dt)
    if self.dead or self.done or self.speed==0 then return end
    local c,gen=self.clip,self.generation
    local ms=dt*self.speed*1000
    self.elapsed+=ms
    self.clock+=ms
    while self.elapsed+0.000001>=c.frames[self.index].ms do
        self.elapsed-=c.frames[self.index].ms
        if self.index==#c.frames then
            if c.loop then
                self.index,self.clock=1,self.elapsed
            else
                local callback=self.onEnd
                self.done=true
                if c.hits then self:Play("idle") else self:Render() end
                if callback then callback() end
                return
            end
        else
            self.index+=1
        end
        local f=c.frames[self.index]
        if f.hit and self.onHit then
            self.onHit(self.index, c == data.body.ult and (self.target or {112,116}) or f.tip or f.hand)
            if self.dead or gen~=self.generation then return end
        end
    end
    self:Render()
end

function Player:Destroy()
    if self.dead then return end
    self.dead=true
    self.tick:Disconnect()
    self.cleanup:Disconnect()
    for _,im in ipairs(self.layers) do im:Destroy() end
end
return Player
