// Replace the logo atlas while retaining the game's vehicle render states.
texture LiveryTexture;

technique replace
{
    pass P0
    {
        Texture[0] = LiveryTexture;
    }
}
