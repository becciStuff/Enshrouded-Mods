using System;
using System.Collections.Generic;
using System.Text.Json;
using Kiln;

namespace FunctionalFurniture;

public sealed class FunctionalFurnitureMod : Mod
{
    private const string ModId = "becci-functional-furniture";

    private const string FurnitureWorkbench =
        ModId + ".furniture-workbench";

    private sealed record FurnitureRecipe(
        string Name,
        string OriginalItem,
        uint OriginalRecipeId,
        uint FunctionalRecipeId);

    private readonly List<FurnitureRecipe> furnitureRecipes = new();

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

            DiscoverFurniture();

            ApplyFurnitureCosts(config.Value);
            ApplyCabinetUpgradeCosts();
        });

        config.Changed += e =>
        {
            Log.Info("Furniture configuration changed.");

            if (!Content.Ready || !World.Status.WorldLive)
                return;

            ApplyFurnitureCosts(config.Value);
        };
    }

    private void DiscoverFurniture()
    {
        furnitureRecipes.Clear();

        if (!Capabilities.Is("content.new"))
        {
            Log.Warn("Furniture discovery: content.new unavailable.");
            return;
        }

        Log.Info("Starting automatic furniture discovery.");

        var items = new Dictionary<string, string>();
        var recipes = new List<(uint Id, string Name, string Json)>();
        var customRecipeIds = new HashSet<uint>();

        // Collect registered item and recipe definitions.
        foreach (var definition in NewContent.Definitions())
        {
            if (definition.Kind == ContentKind.Recipes)
                customRecipeIds.Add(definition.Id);

            if (definition.Mod != ModId ||
                definition.State != "registered")
                continue;

            var definitionJson = definition.DefinitionJson;

            if (string.IsNullOrWhiteSpace(definitionJson))
            {
                Log.Warn(
                    $"Missing definition JSON: {definition.Name}");

                continue;
            }

            if (definition.Kind == ContentKind.Items)
            {
                using var document = JsonDocument.Parse(
                    definitionJson);

                var root = document.RootElement;

                if (root.TryGetProperty("base", out var baseItem))
                {
                    var originalItem = baseItem.GetString();

                    if (!string.IsNullOrWhiteSpace(originalItem))
                        items[definition.Name] = originalItem;
                }
            }

            if (definition.Kind == ContentKind.Recipes)
            {
                recipes.Add((
                    definition.Id,
                    definition.Name,
                    definitionJson));
            }
        }

        // Find functional furniture conversion recipes.
        foreach (var recipe in recipes)
        {
            using var document = JsonDocument.Parse(recipe.Json);
            var root = document.RootElement;

            if (!root.TryGetProperty("stationItem", out var station) ||
                station.GetString() != FurnitureWorkbench)
                continue;

            if (!root.TryGetProperty("outputs", out var outputs) ||
                outputs.GetArrayLength() != 1)
                continue;

            var outputName = outputs[0]
                .GetProperty("item")
                .GetString();

            if (outputName == null ||
                !items.TryGetValue(outputName, out var originalItem))
                continue;

            if (!root.TryGetProperty("inputs", out var inputs))
                continue;

            // A functional conversion requires its original
            // decorative item in the registered recipe definition.
            bool requiresDecorativeItem = false;

            foreach (var input in inputs.EnumerateArray())
            {
                if (input.GetProperty("item").GetString() ==
                    originalItem)
                {
                    requiresDecorativeItem = true;
                    break;
                }
            }

            if (!requiresDecorativeItem)
                continue;

            // Isolated 24-slot chest pricing prototype.
            // Other furniture retains its existing conversion pricing.
            var originalRecipe = originalItem ==
                "Prop_Decoration_T1_Cabinet_Carved_Wooden"
                ? Content.Recipes.Get("Prop_Storage_24_T1")
                : FindOriginalRecipe(originalItem, customRecipeIds);

            if (originalRecipe == null)
            {
                Log.Warn($"{outputName}: pricing reference unavailable; recipe left unchanged.");
                continue;
            }

            furnitureRecipes.Add(new FurnitureRecipe(
                outputName,
                originalItem,
                originalRecipe.Id,
                recipe.Id));

            Log.Info(
                $"Furniture discovered: {outputName} | " +
                $"Original item: {originalItem} | " +
                $"Original recipe: 0x{originalRecipe.Id:x8} | " +
                $"Functional recipe: 0x{recipe.Id:x8}");
        }

        Log.Info(
            $"Furniture discovery complete: " +
            $"{furnitureRecipes.Count} functional recipes.");
    }

    // Isolated upgrade pricing prototype: identify our registered recipes
    // by their output and route, not by hardcoded material quantities.
    private void ApplyCabinetUpgradeCosts()
    {
        if (!Capabilities.Is("content.new"))
            return;

        foreach (var definition in NewContent.Definitions())
        {
            if (definition.Mod != ModId ||
                definition.Kind != ContentKind.Recipes ||
                definition.State != "registered" ||
                string.IsNullOrWhiteSpace(definition.DefinitionJson))
                continue;

            using var document = JsonDocument.Parse(definition.DefinitionJson);
            var root = document.RootElement;
            if (!root.TryGetProperty("outputs", out var outputs) ||
                outputs.GetArrayLength() != 1)
                continue;

            var output = outputs[0].GetProperty("item").GetString();
            bool workbench = root.TryGetProperty("stationItem", out var station)
                && station.GetString() == FurnitureWorkbench;

            string reference;
            if (output == ModId + ".carved-cabinet-magical")
                reference = "Prop_Storage_Enchant_to_24_T1";
            else if (output == ModId + ".carved-cabinet-32-magical" &&
                definition.Id == 0xf1449909u)
                reference = "Prop_Storage_Enchant_to_32_T2";
            else if (output == ModId + ".carved-cabinet-32" &&
                definition.Id == 0x95977b78u)
                reference = "Prop_Storage_Upgrade_to_32_T2";
            else if (output == ModId + ".carved-cabinet-32-magical" &&
                definition.Id == BlockIds.Fnv(BlockIds.Derive(
                    ModId, "recipe", "recipes/carved-cabinet-magical-enlarge")))
                reference = "Prop_Storage_Upgrade_to_32_T2_Magic";
            else
                continue;

            var source = Content.Recipes.Get(reference);
            var target = Content.Recipes.Get(definition.Id);
            if (source == null || target == null)
            {
                Log.Warn($"{definition.Name}: upgrade pricing lookup failed.");
                continue;
            }

            var ingredients = new List<RecipeStack>();
            foreach (var ingredient in source.Inputs)
                if (ingredient.Count > 0)
                    ingredients.Add(ingredient);

            if (ingredients.Count == 0)
            {
                Log.Warn($"{definition.Name}: empty upgrade pricing reference.");
                continue;
            }

            if (workbench)
                ingredients.Insert(0, RecipeStack.Of(ModId + ".carved-cabinet", 1));

            target.SetInputs(ingredients);
            Log.Info($"{definition.Name}: upgrade pricing copied from {reference}.");
        }
    }

    private ContentEntry? FindOriginalRecipe(
        string originalItem,
        HashSet<uint> customRecipeIds)
    {
        RecipeStack originalStack;

        try
        {
            originalStack = RecipeStack.Of(originalItem, 1);
        }
        catch (ArgumentException)
        {
            Log.Warn(
                $"Original furniture item not found: {originalItem}");

            return null;
        }

        ContentEntry? match = null;

        foreach (var recipe in Content.Recipes)
        {
            // Exclude recipes registered by mods.
            if (customRecipeIds.Contains(recipe.Id))
                continue;

            foreach (var output in recipe.Outputs)
            {
                if (!output.Item.Equals(originalStack.Item))
                    continue;

                if (match != null)
                {
                    Log.Warn(
                        $"Multiple original recipes found for " +
                        $"{originalItem}. Recipe left unchanged.");

                    return null;
                }

                if (output.Count != 1)
                {
                    Log.Warn(
                        $"Unsupported output quantity for " +
                        $"{originalItem}. Recipe left unchanged.");

                    return null;
                }

                match = recipe;
                break;
            }
        }

        if (match == null)
        {
            Log.Warn(
                $"No original recipe found for {originalItem}.");
        }

        return match;
    }

    private void ApplyFurnitureCosts(FurnitureConfig settings)
    {
        if (!Content.Ready)
            return;

        foreach (var furniture in furnitureRecipes)
        {
            ApplyRecipeCost(
                settings,
                furniture.Name,
                furniture.OriginalItem,
                furniture.OriginalRecipeId,
                furniture.FunctionalRecipeId);
        }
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
            if (ingredient.Count <= 0)
                continue;

            ingredients.Add(ingredient);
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
            Log.Info(
                $"{furnitureName}: configured ingredient: {ingredient}");
        }
    }
}