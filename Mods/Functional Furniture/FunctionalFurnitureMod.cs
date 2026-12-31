using System;
using System.Collections.Generic;
using Kiln;

namespace FunctionalFurniture;

public sealed class FunctionalFurnitureMod : Mod
{
    public override void OnLoad()
    {
        var config = Config.Register<FurnitureConfig>(
            ConfigKind.Server);

        Log.Info("Functional Furniture configuration registered.");

        if (!Capabilities.Is("kiln.content"))
        {
            Log.Warn("Kiln Content capability is unavailable.");
            return;
        }

        Content.OnReady(_ =>
        {
            Log.Info("Applying initial furniture configuration.");
            ApplyFurnitureCosts(config.Value);
        });

        config.Changed += e =>
        {
            Log.Info("Furniture configuration changed.");

            if (!Content.Ready || !World.Status.WorldLive)
                return;

            ApplyFurnitureCosts(config.Value);
        };
    }

    private void ApplyFurnitureCosts(FurnitureConfig settings)
    {
        if (!Content.Ready)
            return;

        // Carved Wooden furniture
        ApplyRecipeCost(
            settings,
            "Large Carved Wooden Cabinet",
            "Prop_Decoration_T1_Cabinet_Carved_Wooden_Large",
            0x0f11b46au,
            0x02811481u);

        // Primitive Stone furniture
        ApplyRecipeCost(
            settings,
            "Primitive Stone Shelf",
            "Prop_Decoration_T3_Cabinet_Primitive",
            0xc6102684u,
            0x66be8eb5u);
    }

    private void ApplyRecipeCost(
        FurnitureConfig settings,
        string furnitureName,
        string originalItem,
        uint originalRecipeId,
        uint functionalRecipeId)
    {
        var original = Content.Recipes.Get(originalRecipeId);
        var functional = Content.Recipes.Get(functionalRecipeId);

        if (original == null || functional == null)
        {
            Log.Warn($"{furnitureName}: recipe lookup failed.");
            return;
        }

        var ingredients = new List<RecipeStack>();

        if (settings.RequireOriginalFurniture)
        {
            ingredients.Add(RecipeStack.Of(originalItem, 1));
        }

        foreach (var ingredient in original.Inputs)
        {
            int quantity = (int)Math.Ceiling(
                ingredient.Count *
                (settings.ConversionCostPercentage / 100.0));

            if (quantity <= 0)
                continue;

            ingredients.Add(new RecipeStack(
                ingredient.Item,
                quantity,
                ingredient.Category));
        }

        if (ingredients.Count == 0)
        {
            Log.Warn(
                $"{furnitureName}: configuration produces an empty recipe. " +
                "Existing ingredients retained.");

            return;
        }

        functional.SetInputs(ingredients);

        Log.Info($"{furnitureName}: functional recipe configured.");

        foreach (var ingredient in functional.Inputs)
        {
            Log.Info($"{furnitureName}: configured ingredient: {ingredient}");
        }
    }
}