local GameConstants = require(script.Parent.GameConstants)

local PolicyDeck = {}
PolicyDeck.__index = PolicyDeck

function PolicyDeck.new(rng)
    local self = setmetatable({}, PolicyDeck)
    self._rng = rng or Random.new()
    self:reset()
    return self
end

function PolicyDeck:reset()
    self.drawPile = {}
    self.discardPile = {}

    for _ = 1, GameConstants.PolicyCounts.Democracy do
        table.insert(self.drawPile, GameConstants.Policy.Democracy)
    end

    for _ = 1, GameConstants.PolicyCounts.Autocracy do
        table.insert(self.drawPile, GameConstants.Policy.Autocracy)
    end

    self:shuffle()
end

function PolicyDeck:shuffle()
    for i = #self.drawPile, 2, -1 do
        local swapIndex = self._rng:NextInteger(1, i)
        self.drawPile[i], self.drawPile[swapIndex] = self.drawPile[swapIndex], self.drawPile[i]
    end
end

function PolicyDeck:draw(count)
    local cards = {}
    for _ = 1, count do
        if #self.drawPile == 0 then
            self:rebuildFromDiscard()
        end
        table.insert(cards, table.remove(self.drawPile, #self.drawPile))
    end
    return cards
end

function PolicyDeck:discard(cards)
    for _, card in ipairs(cards) do
        table.insert(self.discardPile, card)
    end
end

function PolicyDeck:peek(count)
    local peeked = {}
    for i = 1, math.min(count, #self.drawPile) do
        table.insert(peeked, self.drawPile[#self.drawPile - i + 1])
    end
    return peeked
end

function PolicyDeck:rebuildFromDiscard()
    for _, card in ipairs(self.discardPile) do
        table.insert(self.drawPile, card)
    end
    self.discardPile = {}
    self:shuffle()
end

return PolicyDeck
