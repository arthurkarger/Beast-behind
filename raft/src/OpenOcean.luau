-- Other sea events can opt into the same drift generator.
return {id="open",name="Open ocean",weight=100,rarity="common",duration="day",
    intensity=1,variations={"open"},requires=function() return true end,
    start=function(ctx) ctx.startDrift() end,
    finish=function(ctx) ctx.stopDrift() end,
    cleanup=function(ctx) ctx.clearDrift() end}
