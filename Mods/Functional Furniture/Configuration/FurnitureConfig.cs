using Kiln;

namespace FunctionalFurniture;

public sealed class FurnitureConfig
{
    [Synced]
    [Comment("Require the original decorative furniture when crafting functional furniture.")]
    public bool RequireOriginalFurniture { get; set; } = true;

    [Synced]
    [Range(100, 300, 25)]
    [Comment("Additional crafting materials as a percentage of the original furniture recipe.")]
    public int ConversionCostPercentage { get; set; } = 100;
}