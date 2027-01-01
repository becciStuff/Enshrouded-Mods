using Kiln;

namespace FunctionalEmbervale;

public sealed class FurnitureConfig
{
    [Synced]
    [Comment("Require the original decorative furniture when crafting functional furniture.")]
    public bool RequireOriginalFurniture { get; set; } = true;
}