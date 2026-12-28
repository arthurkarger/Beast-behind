-- Server-only module, registered exclusively in Studio.
return function(id,tone)
    return {id=id,name="Studio "..id,manual=true,rarity="test",weight=40,duration="day",
        intensity=.5,variations={-1,1},requires=function(ctx) return ctx.studio end,
        start=function(ctx)
            ctx.startDrift()
            local marker=Instance.new("Part")
            marker.Name=id.." day "..ctx.day
            marker.Size=Vector3.new(2,9,2)
            marker.Anchored=true
            marker.CanCollide=false
            marker.Color=tone
            marker.Position=Vector3.new(ctx.variant*33,4,-30)
            marker.Parent=ctx.folder
            ctx.own(marker)
        end,
        finish=function(ctx) ctx.stopDrift() end,
        cleanup=function(ctx) ctx.clearDrift() end}
end
