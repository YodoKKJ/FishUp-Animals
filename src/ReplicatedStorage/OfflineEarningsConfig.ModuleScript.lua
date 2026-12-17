return {
    Enabled = true,
    SecondsPerDay = 86400,
    MaxOfflineSeconds = 43200,
    IncomeFactor = 0.3,
    MaxBalance = 9e18,
    MaxMoneyMultiplier = 100,
    RefreshEvery = 1,
UI = {
        GuiName = "OfflineEarningsGui",
        MaxWidth = 840,
        RowHeight = 56,
        AmountColor = Color3.fromRGB(71, 255, 41),
        ScreenInsets = "DeviceSafeInsets",
        TopMargin = 6,
        HorizontalMargin = 18,
    },
    Window = {
        GuiName = "OfflineEarningsWindowGui",
        Icon = "rbxassetid://79883874158545",
        OpenDelay = 0.6,
    },
    Region = {
        FenceInset = 1,
        BelowGround = 6,
        AboveGround = 18,
    },
}
