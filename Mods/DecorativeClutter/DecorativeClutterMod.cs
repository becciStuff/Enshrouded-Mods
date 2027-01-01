using Kiln;

namespace DecorativeClutter;

public sealed class DecorativeClutterMod : Mod
{
    public override void OnLoad()
    {
        Blocks.Define("decorative-iron-bar", new PropBlock
        {
            Name = "Decorative Iron Bars",
            Description = "A stack of iron bars for decorating your home or workshop.",
            // Verified vanilla iconModel: a20f2917-ab48-4ef3-a832-5ef0a318ab1e
            Visual = new VisualBlock
            {
                Model = "item:Material_T4_Iron_Bar",
                Icon = "item:Material_T4_Iron_Bar"
            },
            Placement = new PlacementBlock { On = Surface.Floor, InBase = true },
            Recipe = new RecipeBlock
            {
                Station = "0x8996a8c4", // Decoration Workbench
                Needs = { ["Material_T4_Iron_Bar"] = 1 }
            }
        });
    }
}
