using System;
using System.Collections.Generic;
using System.Text.Json;
using Kiln;

namespace FunctionalFurniture;

public sealed partial class FunctionalFurnitureMod : Mod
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

    internal bool FurnitureConfigured { get; private set; }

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

            LoadPricing();
            DiscoverFurniture();

            ApplyFurnitureCosts(config.Value);
            ApplyUpgradeCosts();
            ApplyFurnitureUnlocks();
            FurnitureConfigured = true;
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

            var reference = PricingReference(outputName, "construction");
            var originalRecipe = reference != null
                ? Content.Recipes.Get(reference)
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

    private readonly Dictionary<string, int> capacities = new();
    private readonly Dictionary<string, string> workbenchEnchantInputs = new();
    private readonly Dictionary<uint, string> upgradeRoutes = new();
    private Dictionary<string, Dictionary<string, string>> pricing = new();

    private void LoadPricing()
    {
        capacities.Clear();
        workbenchEnchantInputs.Clear();
        upgradeRoutes.Clear();

        var assembly = typeof(FunctionalFurnitureMod).Assembly;
        using var pricingStream = assembly.GetManifestResourceStream("StoragePricing.json")
            ?? throw new InvalidOperationException("StoragePricing.json missing.");
        pricing = JsonSerializer.Deserialize<Dictionary<string, Dictionary<string, string>>>(pricingStream)
            ?? throw new InvalidOperationException("StoragePricing.json empty.");

        foreach (var resource in assembly.GetManifestResourceNames())
        {
            if (!resource.StartsWith("FurnitureBlocks.", StringComparison.Ordinal))
                continue;

            using var stream = assembly.GetManifestResourceStream(resource)!;
            using var document = JsonDocument.Parse(stream);
            if (!document.RootElement.TryGetProperty("containers", out var containers))
                continue;

            foreach (var container in containers.EnumerateObject())
            {
                var block = container.Value;
                var name = ModId + "." + container.Name;
                var slots = block.GetProperty("slots").GetInt32();
                capacities[name] = slots;
                bool magical = block.TryGetProperty("craftingStock", out var stock) && stock.GetBoolean();

                if (magical && block.TryGetProperty("recipe", out var recipe) &&
                    recipe.TryGetProperty("needs", out var needs))
                {
                    foreach (var ingredient in needs.EnumerateObject())
                    {
                        if (containers.TryGetProperty(ingredient.Name, out var donor) &&
                            donor.GetProperty("slots").GetInt32() == slots &&
                            donor.TryGetProperty("craftingStock", out var donorStock) &&
                            !donorStock.GetBoolean())
                            workbenchEnchantInputs[name] = ModId + "." + ingredient.Name;
                    }
                }

                if (!block.TryGetProperty("tweakPlaced", out var tweaks))
                    continue;

                RegisterUpgrade(tweaks, "UpgradeStorage.enchantConfig.recipeReference", "enchant");
                RegisterUpgrade(tweaks, "UpgradeStorage.increaseSizeConfig.recipeReference",
                    magical ? "magicalEnlarge" : "enlarge");
            }
        }

        Log.Info($"Storage pricing loaded: {pricing.Count} tiers, {capacities.Count} containers.");
    }

    private void RegisterUpgrade(JsonElement tweaks, string field, string route)
    {
        if (tweaks.TryGetProperty(field, out var value) &&
            Guid.TryParse(value.GetString(), out var guid) && guid != Guid.Empty)
            upgradeRoutes[BlockIds.Fnv(guid)] = route;
    }

    private string? PricingReference(string? output, string route)
    {
        if (output != null && capacities.TryGetValue(output, out var slots) &&
            pricing.TryGetValue(slots.ToString(), out var tier) &&
            tier.TryGetValue(route, out var reference))
            return reference;
        return null;
    }

    private void ApplyUpgradeCosts()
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

            string? donor = null;
            string? route;
            if (workbench && output != null && workbenchEnchantInputs.TryGetValue(output, out donor))
                route = "enchant";
            else if (!upgradeRoutes.TryGetValue(definition.Id, out route) || route == null)
                continue;

            var reference = PricingReference(output, route);
            if (reference == null)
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

            if (donor != null)
                ingredients.Insert(0, RecipeStack.Of(donor, 1));

            target.SetInputs(ingredients);
            Log.Info($"{definition.Name}: upgrade pricing copied from {reference}.");
        }
    }

    private void ApplyFurnitureUnlocks()
    {
        if (!Capabilities.Is("content.new"))
            return;

        var fields = new List<string>();
        foreach (var field in Content.Recipes.Fields)
        {
            if (!field.Path.StartsWith("knowledgeRequirement.", StringComparison.Ordinal))
                continue;
            if (!field.Writable)
            {
                Log.Warn($"Furniture unlock: read-only field {field.Path}; inheritance skipped.");
                return;
            }
            fields.Add(field.Path);
        }
        if (fields.Count != 5)
        {
            Log.Warn($"Furniture unlock: expected five requirement fields, found {fields.Count}; inheritance skipped.");
            return;
        }

        var customRecipeIds = new HashSet<uint>();
        foreach (var definition in NewContent.Definitions())
            if (definition.Kind == ContentKind.Recipes)
                customRecipeIds.Add(definition.Id);

        foreach (var furniture in furnitureRecipes)
        {
            var source = FindOriginalRecipe(furniture.OriginalItem, customRecipeIds);
            if (source == null)
                continue;

            foreach (var definition in NewContent.Definitions())
            {
                if (definition.Mod != ModId || definition.Kind != ContentKind.Recipes ||
                    definition.State != "registered" ||
                    string.IsNullOrWhiteSpace(definition.DefinitionJson))
                    continue;

                using var document = JsonDocument.Parse(definition.DefinitionJson);
                var root = document.RootElement;
                if (!root.TryGetProperty("stationItem", out var station) ||
                    station.GetString() != FurnitureWorkbench ||
                    !root.TryGetProperty("outputs", out var outputs) ||
                    outputs.GetArrayLength() != 1)
                    continue;

                var output = outputs[0].GetProperty("item").GetString();
                if (definition.Id != furniture.FunctionalRecipeId &&
                    (output == null || !workbenchEnchantInputs.TryGetValue(output, out var donor) ||
                     donor != furniture.Name))
                    continue;

                var target = Content.Recipes.Get(definition.Id);
                if (target == null)
                    continue;

                var values = new Dictionary<string, double>();
                var changed = new List<string>();
                try
                {
                    foreach (var field in fields)
                        values[field] = source.GetNumber(field);

                    foreach (var field in fields)
                    {
                        target.Set(field, values[field]);
                        changed.Add(field);
                        if (target.GetNumber(field) != values[field])
                            throw new InvalidOperationException($"Readback mismatch: {field}");
                    }
                    Log.Info($"{definition.Name}: unlock copied from 0x{source.Id:x8}: " +
                        string.Join(", ", values));
                }
                catch (Exception ex)
                {
                    foreach (var field in changed)
                        target.Reset(field);
                    Log.Warn($"{definition.Name}: unlock inheritance failed: {ex.Message}");
                }
            }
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