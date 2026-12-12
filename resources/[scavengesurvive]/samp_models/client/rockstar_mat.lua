addEventHandler("onClientResourceStart", resourceRoot, function()
    -- Sample the original mat artwork and add close-range fibre detail.
    local shader, technique = dxCreateShader("client/rockstar_mat.fx", 0, 0, false, "object")
    if shader and technique == "coir_detail" then
        engineApplyShaderToWorldTexture(shader, "ws_doormat")
    end
end)
