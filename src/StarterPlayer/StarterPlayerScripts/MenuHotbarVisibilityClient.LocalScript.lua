local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local playerGui=Players.LocalPlayer:WaitForChild("PlayerGui")
require(RS.Shared:WaitForChild("MenuHotbarVisibility")).Start(playerGui,{
 HotbarPath={"PetBag","Hotbar"},
 MenuPaths={
  {"SellShopGui","SellShop"},
  {"ShopGui","Shop"},
  {"ShopGui","Shop","GiftWindow"},
  {"TrailShopGui","TrailShop"},
  {"BaitShopGui","BaitShop"},
  {"PetIndexGui","Index"},
   {"SettingsPanel","Settings"},
  {"AutoSellGui","Panel"},
  {"GamePanels","FreeRewards"},
  {"ActivePetsGui","ActivePets"},
  {"AdminPanel","Admin"},
  {"AdminPanel","Confirm"},
  {"DailyRewardsPanel","Daily"},
  {"FriendBoostPanel","FriendBoost"},
  {"PlaytimeRewardsPanel","Rewards"},
  {"TradePanel","TradePlayers"},
  {"TradePanel","Trade"},
 }
})
