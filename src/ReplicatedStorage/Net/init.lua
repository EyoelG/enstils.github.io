local Signals = require(script.Parent.Parent.Shared.Signals)

local Net = {}
Net.__index = Net

function Net.new(remoteName)
    local remote = Signals[remoteName]
    assert(remote, string.format("Remote '%s' is not registered", tostring(remoteName)))

    local self = {
        Remote = remote,
    }
    return setmetatable(self, Net)
end

function Net:FireServer(...)
    self.Remote:FireServer(...)
end

function Net:FireClient(player, ...)
    self.Remote:FireClient(player, ...)
end

function Net:FireAllClients(...)
    self.Remote:FireAllClients(...)
end

function Net:Connect(callback)
    return self.Remote.OnServerEvent:Connect(callback)
end

function Net:ConnectClient(callback)
    return self.Remote.OnClientEvent:Connect(callback)
end

return setmetatable({}, {
    __index = function(_, remoteName)
        return Net.new(remoteName)
    end,
})
