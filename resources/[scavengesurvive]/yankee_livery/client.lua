addEventHandler("onClientResourceStart", resourceRoot, function()
    local texture = dxCreateTexture("county-supply-side.png", "dxt1", true, "clamp")
    local shader = texture and dxCreateShader("livery.fx", 0, 0, false, "vehicle")
    if not shader
        or not dxSetShaderValue(shader, "LiveryTexture", texture)
        or not engineApplyShaderToWorldTexture(shader, "yankee92logos")
    then
        if shader then
            destroyElement(shader)
        end
        if texture then
            destroyElement(texture)
        end
        outputDebugString("yankee_livery: failed to apply the Yankee logo atlas", 1)
    end
end)


