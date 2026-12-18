return {
 -- what a reward is worth right now: the listed Amount is the minimum, it grows with the player
 -- (coins: a quarter of the income you'd earn in the minutes waited; strength: 15% of the way to the next world)
 AmountFor = function(d, player)
  local base = tonumber(d.Amount) or 0
  if d.Kind == "Coins" then
   local income = 0
   local map = workspace:FindFirstChild("GameWorld")
   local f = map and map:FindFirstChild("PlacedAnimals")
   for _, m in ipairs(f and f:GetChildren() or {}) do
    if m:GetAttribute("OwnerUserId") == player.UserId then income += tonumber(m:GetAttribute("Income")) or 0 end
   end
   return math.floor(math.max(base, income * (d.Minutes or (d.Seconds and d.Seconds / 60) or 10) * 60 * 0.25))
  elseif d.Kind == "Speed" then
   local ok, G = pcall(require, game:GetService("ReplicatedStorage"):WaitForChild("GameConfig"))
   if not (ok and G.levelOf) then return base end
   local xp = tonumber(player:GetAttribute("XP")) or 0
   local lv = G.levelOf(xp)
   local here, nextNeed = G.POWER_N[lv] or 0, G.POWER_N[lv + 1]
   local gap = nextNeed and (nextNeed - here) or (G.POWER_N[#G.POWER_N] or 0) * 0.05
   return math.floor(math.max(base, gap * 0.15))
  end
  return base
 end,
 Enabled = true,
 UpdateSeconds = 1,
 ClaimCooldown = 0.5,
 UI = {
  Title = "Playtime Rewards",
  DefaultIcon = "rbxassetid://74152643619321",
  SpeedIcon = "rbxassetid://127366082699138",
  CoinsIcon = "rbxassetid://79883874158545",
  Columns = 4,
 },
 Rewards = {
  {Id="1", Minutes=2, Kind="Speed", Amount=150},
  {Id="2", Minutes=5, Kind="Coins", Amount=500},
  {Id="3", Minutes=10, Kind="Coins", Amount=2000},
  {Id="4", Minutes=15, Kind="Coins", Amount=5000},
  {Id="5", Minutes=20, Kind="Speed", Amount=2000},
  {Id="6", Minutes=25, Kind="Speed", Amount=5000},
  {Id="7", Minutes=30, Kind="Coins", Amount=20000},
  {Id="8", Minutes=40, Kind="Speed", Amount=20000},
  {Id="9", Minutes=50, Kind="Coins", Amount=60000},
  {Id="10", Minutes=60, Kind="Coins", Amount=150000},
  {Id="11", Minutes=90, Kind="Speed", Amount=150000},
  {Id="12", Minutes=120, Kind="Coins", Amount=800000},
 },
}
