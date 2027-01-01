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
}
