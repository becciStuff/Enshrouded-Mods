using System;
using System.Text.Json;
using Kiln;
using Kiln.Testing;
using Assert = Kiln.Testing.Assert;

namespace FunctionalFurniture;

public sealed class FurnitureTests
{
    [KilnTest]
    public void Furniture_variants_are_registered()
    {
        if (!Content.Available)
            Assert.Skip("Requires live game content.");

        Assert.True(Content.Ready);
        var assembly = typeof(FunctionalFurnitureMod).Assembly;
        int count = 0;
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
                var name = "becci-functional-furniture." + container.Name;
                if (Content.Items.Get(name) == null)
                    throw new InvalidOperationException($"Missing registered furniture: {name}");
                count++;
            }
        }
        Assert.True(count > 0);
    }

    private static System.Collections.Generic.IEnumerable<JsonElement> Families()
    {
        var assembly = typeof(FunctionalFurnitureMod).Assembly;
        foreach (var resource in assembly.GetManifestResourceNames())
        {
            if (!resource.StartsWith("FurnitureBlocks.", StringComparison.Ordinal))
                continue;
            using var stream = assembly.GetManifestResourceStream(resource)!;
            using var document = JsonDocument.Parse(stream);
            if (document.RootElement.TryGetProperty("containers", out _))
                yield return document.RootElement.Clone();
        }
    }

    [KilnTest]
    public void Native_upgrade_recipes_have_correct_outputs_and_prices()
    {
        if (!Content.Available)
            Assert.Skip("Requires live game content.");
        Assert.True(Content.Ready);
        using var stream = typeof(FunctionalFurnitureMod).Assembly.GetManifestResourceStream("StoragePricing.json")!;
        using var pricing = JsonDocument.Parse(stream);
        int checkedRecipes = 0;
        foreach (var family in Families())
        {
            if (!family.TryGetProperty("recipes", out var recipes))
                continue;
            var containers = family.GetProperty("containers");
            foreach (var recipe in recipes.EnumerateObject())
            {
                var key = recipe.Name;
                bool enchant = key.EndsWith("-enchant", StringComparison.Ordinal);
                bool enlarge = key.EndsWith("-enlarge", StringComparison.Ordinal);
                if (!enchant && !enlarge)
                    continue;
                var sourceKey = key.Substring(0, key.LastIndexOf('-'));
                var source = containers.GetProperty(sourceKey);
                var outputKey = recipe.Value.GetProperty("output").GetString()!;
                var output = containers.GetProperty(outputKey);
                int slots = output.GetProperty("slots").GetInt32();
                bool magic = output.GetProperty("craftingStock").GetBoolean();
                bool sourceMagic = source.GetProperty("craftingStock").GetBoolean();
                if (enchant ? (sourceMagic || !magic || slots != source.GetProperty("slots").GetInt32())
                            : (sourceMagic != magic || slots <= source.GetProperty("slots").GetInt32()))
                    throw new InvalidOperationException($"Invalid upgrade destination: {key}");
                var id = BlockIds.Fnv(BlockIds.Derive("becci-functional-furniture", "recipe", "recipes/" + key));
                var actual = Content.Recipes.Get(id)
                    ?? throw new InvalidOperationException($"Missing upgrade recipe: {key}");
                var expected = RecipeStack.Of("becci-functional-furniture." + outputKey, 1);
                if (actual.Outputs.Count != 1 || !actual.Outputs[0].Equals(expected))
                    throw new InvalidOperationException($"Incorrect live recipe output: {key}");
                var route = enchant ? "enchant" : magic ? "magicalEnlarge" : "enlarge";
                if (pricing.RootElement.TryGetProperty(slots.ToString(), out var tier) &&
                    tier.TryGetProperty(route, out var reference))
                {
                    var vanilla = Content.Recipes.Get(reference.GetString()!)
                        ?? throw new InvalidOperationException($"Missing vanilla recipe: {reference}");
                    if (!SameIngredients(actual, vanilla))
                        throw new InvalidOperationException($"Incorrect live upgrade price: {key}");
                }
                checkedRecipes++;
            }
        }
        Assert.True(checkedRecipes > 0);
    }

    private static bool SameIngredients(ContentEntry actual, ContentEntry expected)
    {
        var remaining = new System.Collections.Generic.List<RecipeStack>();
        foreach (var stack in expected.Inputs)
            if (stack.Count > 0)
                remaining.Add(stack);
        foreach (var stack in actual.Inputs)
            if (stack.Count > 0 && !remaining.Remove(stack))
                return false;
        return remaining.Count == 0;
    }
}
