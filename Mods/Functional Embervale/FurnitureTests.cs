using System;
using System.Text.Json;
using Kiln;
using Kiln.Testing;
using Assert = Kiln.Testing.Assert;

namespace FunctionalEmbervale;

public sealed partial class FunctionalEmbervaleMod
{
    [KilnTest]
    public async System.Threading.Tasks.Task Furniture_variants_are_registered(TestContext context)
    {
        if (!Content.Available)
            Assert.Skip("Requires live game content.");
        await context.Until(() => FurnitureConfigured,
            TimeSpan.FromSeconds(10), "furniture configuration to finish");
        Assert.True(Content.Ready);
        var assembly = typeof(FunctionalEmbervaleMod).Assembly;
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
                var name = "becci-functional-embervale." + container.Name;
                if (Content.Items.Get(name) == null)
                    throw new InvalidOperationException($"Missing registered furniture: {name}");
                count++;
            }
        }
        Assert.True(count > 0);
    }

    private static System.Collections.Generic.IEnumerable<JsonElement> Families()
    {
        var assembly = typeof(FunctionalEmbervaleMod).Assembly;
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
    public async System.Threading.Tasks.Task Native_upgrade_recipes_have_correct_outputs_and_prices(TestContext context)
    {
        if (!Content.Available)
            Assert.Skip("Requires live game content.");
        await context.Until(() => FurnitureConfigured,
            TimeSpan.FromSeconds(10), "furniture configuration to finish");
        Assert.True(Content.Ready);
        using var stream = typeof(FunctionalEmbervaleMod).Assembly.GetManifestResourceStream("StoragePricing.json")!;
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
                var id = BlockIds.Fnv(BlockIds.Derive("becci-functional-embervale", "recipe", "recipes/" + key));
                var actual = Content.Recipes.Get(id)
                    ?? throw new InvalidOperationException($"Missing upgrade recipe: {key}");
                var expected = RecipeStack.Of("becci-functional-embervale." + outputKey, 1);
                if (actual.Outputs.Count != 1 || !actual.Outputs[0].Equals(expected))
                    throw new InvalidOperationException($"Incorrect live recipe output: {key}");
                var route = enchant ? "enchant" : magic ? "magicalEnlarge" : "enlarge";
                if (!pricing.RootElement.TryGetProperty(slots.ToString(), out var tier) ||
                    !tier.TryGetProperty(route, out var reference))
                    throw new InvalidOperationException($"Missing upgrade pricing tier: {key}");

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

    [KilnTest]
    public async System.Threading.Tasks.Task Workbench_prices_and_unlocks_match_vanilla(TestContext context)
    {
        if (!Content.Available)
            Assert.Skip("Requires live game content.");
        await context.Until(() => FurnitureConfigured,
            TimeSpan.FromSeconds(10), "furniture configuration to finish");
        Assert.True(Content.Ready);
        if (!Capabilities.Is("content.new"))
            Assert.Skip("Requires registered content definitions.");
        var customIds = new System.Collections.Generic.HashSet<uint>();
        var workbench = new System.Collections.Generic.Dictionary<string, ContentEntry>();
        foreach (var definition in NewContent.Definitions())
        {
            if (definition.Kind != ContentKind.Recipes)
                continue;
            customIds.Add(definition.Id);
            if (definition.Mod != "becci-functional-embervale" ||
                definition.State != "registered" ||
                string.IsNullOrWhiteSpace(definition.DefinitionJson))
                continue;
            using var json = JsonDocument.Parse(definition.DefinitionJson);
            var root = json.RootElement;
            if (!root.TryGetProperty("stationItem", out var station) ||
                station.GetString() != "becci-functional-embervale.furniture-workbench" ||
                !root.TryGetProperty("outputs", out var outputs) || outputs.GetArrayLength() != 1)
                continue;
            workbench.Add(outputs[0].GetProperty("item").GetString()!,
                Content.Recipes.Get(definition.Id) ?? throw new InvalidOperationException("Missing workbench recipe"));
        }
        using var stream = typeof(FunctionalEmbervaleMod).Assembly.GetManifestResourceStream("StoragePricing.json")!;
        using var pricing = JsonDocument.Parse(stream);
        int checkedCount = 0;
        foreach (var family in Families())
        {
            foreach (var container in family.GetProperty("containers").EnumerateObject())
            {
                var block = container.Value;
                if (block.GetProperty("craftingStock").GetBoolean() || !block.TryGetProperty("recipe", out _))
                    continue;
                var name = "becci-functional-embervale." + container.Name;
                var original = block.GetProperty("visual").GetProperty("like").GetString()!;
                var originalStack = RecipeStack.Of(original, 1);
                ContentEntry? vanilla = null;
                foreach (var candidate in Content.Recipes)
                {
                    if (customIds.Contains(candidate.Id))
                        continue;
                    foreach (var output in candidate.Outputs)
                        if (output.Equals(originalStack))
                        {
                            if (vanilla != null)
                                throw new InvalidOperationException($"Ambiguous original recipe: {original}");
                            vanilla = candidate;
                        }
                }
                if (vanilla == null)
                    throw new InvalidOperationException($"Missing original recipe: {original}");
                var ordinary = workbench[name];
                var magical = workbench[name + "-magical"];
                int fields = 0;
                foreach (var field in Content.Recipes.Fields)
                {
                    if (!field.Path.StartsWith("knowledgeRequirement.", StringComparison.Ordinal))
                        continue;
                    fields++;
                    if (ordinary.GetNumber(field.Path) != vanilla.GetNumber(field.Path) ||
                        magical.GetNumber(field.Path) != vanilla.GetNumber(field.Path))
                        throw new InvalidOperationException($"Incorrect unlock: {name}, {field.Path}");
                }
                Assert.Equal(5, fields);
                var slots = block.GetProperty("slots").GetInt32().ToString();
                var tier = pricing.RootElement.GetProperty(slots);
                var construction = Content.Recipes.Get(tier.GetProperty("construction").GetString()!)!;
                var enchant = Content.Recipes.Get(tier.GetProperty("enchant").GetString()!)!;
                if (!MatchesPrice(magical, enchant, RecipeStack.Of(name, 1), false))
                    throw new InvalidOperationException($"Incorrect magical workbench price: {name}");
                if (!MatchesPrice(ordinary, construction, originalStack, true))
                    throw new InvalidOperationException($"Incorrect functional workbench price: {name}");
                checkedCount++;
            }
        }
        Assert.True(checkedCount > 0);
    }

    private static bool MatchesPrice(ContentEntry actual, ContentEntry reference, RecipeStack extra, bool optional)
    {
        var remaining = new System.Collections.Generic.List<RecipeStack>();
        foreach (var stack in actual.Inputs)
            if (stack.Count > 0)
                remaining.Add(stack);
        foreach (var stack in reference.Inputs)
            if (stack.Count > 0 && !remaining.Remove(stack))
                return false;
        return (optional && remaining.Count == 0) ||
            (remaining.Count == 1 && remaining[0].Equals(extra));
    }

    [KilnTest]
    public async System.Threading.Tasks.Task Placed_templates_match_storage_definitions(TestContext context)
    {
        if (!Content.Available)
            Assert.Skip("Requires live game content.");
        await context.Until(() => FurnitureConfigured,
            TimeSpan.FromSeconds(10), "furniture configuration to finish");
        if (!Capabilities.Is("kiln.gamedata"))
            Assert.Skip("Requires live template readback.");

        int count = 0;
        foreach (var family in Families())
            foreach (var container in family.GetProperty("containers").EnumerateObject())
            {
                var block = container.Value;
                var name = "becci-functional-embervale." + container.Name + ".prop";
                var template = Content.Templates.Get(name)
                    ?? throw new InvalidOperationException($"Missing template: {name}");
                var slots = block.GetProperty("slots").GetInt32();
                if (template.GetNumber("InventorySetup.availableSlotCount") != slots)
                    throw new InvalidOperationException($"Incorrect capacity: {name}");

                bool stock;
                try
                {
                    template.GetJson("InventoryCraftingStock");
                    stock = true;
                }
                catch (System.Collections.Generic.KeyNotFoundException)
                {
                    stock = false;
                }
                if (stock != block.GetProperty("craftingStock").GetBoolean())
                    throw new InvalidOperationException($"Incorrect crafting stock: {name}");
                if (stock)
                {
                    var deposit = template.GetJson("InventoryCraftingStock.canReceiveAreaDeposit")?["value"];
                    if (deposit == null || deposit.GetValue<bool>() != block.GetProperty("areaDeposit").GetBoolean())
                        throw new InvalidOperationException($"Incorrect area deposit: {name}");
                }
                count++;
            }
        Assert.True(count > 0);
    }
}
