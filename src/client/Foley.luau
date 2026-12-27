-- One spatial emitter per cue and character. Local playback follows replicated motion.
local Foley={}
local clips={
    step="action_footsteps_plastic.mp3", land="action_jump_land.mp3",
    vault="action_jump.mp3", scrape="action_get_up.mp3", slide="action_falling.ogg",
    -- Add a licensed breathing clip here when available.
}
function Foley.new(root)
    local sounds={}
    for id,file in clips do
        local sound=Instance.new("Sound")
        sound.Name="Movement_"..id
        sound.SoundId="rbxasset://sounds/"..file
        sound.RollOffMinDistance=5
        sound.RollOffMaxDistance=48
        sound.RollOffMode=Enum.RollOffMode.InverseTapered
        sound.Parent=root
        sounds[id]=sound
    end
    return function(id,volume,rate,length)
        local sound=sounds[id]
        if not sound then return end
        sound:Stop()
        sound.Volume=volume
        sound.PlaybackSpeed=rate
        sound:Play()
        if length then
            local generation=(sound:GetAttribute("Cue") or 0)+1
            sound:SetAttribute("Cue",generation)
            task.delay(length,function()
                if sound.Parent and sound:GetAttribute("Cue")==generation then sound:Stop() end
            end)
        end
    end
end
return Foley
