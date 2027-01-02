using System;
using System.Linq;
using System.Threading.Tasks;
using Kiln;

namespace FunctionalEmbervale;

public sealed partial class FunctionalEmbervaleMod
{
    // Source furniture, destination furniture, shared preview item.
    private static readonly (string Source, string Target, string Token)[]
        SharedCabinetUpgradeRoutes =
    {
        // Normal storage expansion.
        ("carved-cabinet",
         "carved-cabinet-32",
         "expansion-token-32"),

        ("carved-cabinet-32",
         "carved-cabinet-40",
         "expansion-token-40"),

        ("carved-cabinet-40",
         "carved-cabinet-56",
         "expansion-token-56"),

        // Magical enchantment.
        ("carved-cabinet",
         "carved-cabinet-magical",
         "enchantment-token-24"),

        ("carved-cabinet-32",
         "carved-cabinet-32-magical",
         "enchantment-token-32"),

        ("carved-cabinet-40",
         "carved-cabinet-40-magical",
         "enchantment-token-40"),

        ("carved-cabinet-56",
         "carved-cabinet-56-magical",
         "enchantment-token-56"),

        // Magical storage expansion.
        ("carved-cabinet-magical",
         "carved-cabinet-32-magical",
         "magical-expansion-token-32"),

        ("carved-cabinet-32-magical",
         "carved-cabinet-40-magical",
         "magical-expansion-token-40"),

        ("carved-cabinet-40-magical",
         "carved-cabinet-56-magical",
         "magical-expansion-token-56")
    };

    private async Task CorrectCabinetUpgradeReturn(
        ContainerActionEvent action)
    {
        if (action.Action != ContainerActionKind.Upgrade ||
            action.Canceled ||
            !FurnitureConfigured ||
            !Capabilities.Is("kiln.build") ||
            !Capabilities.Is("world.tracked_writes"))
            return;

        try
        {
            var original = Build.Prop(action.Container);

            if (original == null)
                return;

            // Identify the possible upgrade routes for this furniture.
            var routes = SharedCabinetUpgradeRoutes
                .Select(route => new
                {
                    Route = route,
                    Source = Content.Templates.Get(
                        ModId + "." + route.Source + ".prop")
                })
                .Where(route =>
                    route.Source != null &&
                    route.Source.Guid == original.Template)
                .Select(route => new
                {
                    route.Route,
                    Target = Content.Templates.Get(
                        ModId + "." + route.Route.Target + ".prop"),
                    Item = Content.Items.Get(
                        ModId + "." + route.Route.Target),
                    Placeholder = Content.Items.Get(
                        ModId + "." + route.Route.Token)
                })
                .ToArray();

            if (routes.Length == 0)
                return;

            if (routes.Any(route =>
                route.Target == null ||
                route.Item == null ||
                route.Placeholder == null))
            {
                Log.Warn(
                    "Cabinet upgrade: unresolved upgrade route.");
                return;
            }

            var sourceGuid = original.Template;
            var p = original.Position;

            const double tolerance = 0.01;

            var min = new WorldPosition(
                p.X - tolerance,
                p.Y - tolerance,
                p.Z - tolerance);

            var max = new WorldPosition(
                p.X + tolerance,
                p.Y + tolerance,
                p.Z + tolerance);

            // Refuse locations containing a pre-existing destination.
            if (Build.Props(min, max).Any(prop =>
                routes.Any(route =>
                    prop.Template == route.Target!.Guid)))
            {
                Log.Warn(
                    "Cabinet upgrade: pre-existing destination.");
                return;
            }

            Log.Info("Cabinet upgrade: observed upgrade request.");

            for (int step = 0; step < 30; step++)
            {
                await Context.Scheduler.NextTick();

                if (!World.Status.WorldLive)
                    return;

                // Find replacements matching any valid destination.
                var matches = Build.Props(min, max)
                    .Where(prop => routes.Any(route =>
                        prop.Template == route.Target!.Guid))
                    .ToArray();

                if (matches.Length > 1)
                {
                    Log.Warn(
                        "Cabinet upgrade: ambiguous replacement; no write.");
                    return;
                }

                if (matches.Length == 0)
                    continue;

                var replacement = matches[0];

                var matchingRoutes = routes
                    .Where(route =>
                        route.Target!.Guid == replacement.Template)
                    .ToArray();

                if (matchingRoutes.Length != 1)
                {
                    Log.Warn(
                        "Cabinet upgrade: ambiguous route; no write.");
                    return;
                }

                var selected = matchingRoutes[0];

                // Confirm that the replacement came from the
                // expected shared recipe.
                if (replacement.ItemId != selected.Placeholder!.Id)
                {
                    Log.Warn(
                        $"Cabinet upgrade: unexpected item " +
                        $"{replacement.ItemId}; expected " +
                        $"{selected.Placeholder.Id}.");
                    return;
                }

                // Wait until the original furniture has disappeared.
                if (Build.Prop(original.Entity)?.Template == sourceGuid)
                    continue;

                // Correct the item returned when furniture is picked up.
                var result = await World.WriteAt(
                    replacement.Entity,
                    "UsedItem",
                    0,
                    selected.Item!.Id);

                if (result.Ok &&
                    Build.Prop(replacement.Entity)?.ItemId ==
                    selected.Item.Id)
                {
                    Log.Info(
                        $"Cabinet upgrade: {selected.Route.Source} -> " +
                        $"{selected.Route.Target}; " +
                        "UsedItem corrected and verified.");
                }
                else
                {
                    Log.Warn(
                        $"Cabinet upgrade: correction not verified: " +
                        $"{result.Reason}");
                }

                return;
            }

            Log.Info(
                "Cabinet upgrade: no matching replacement appeared.");
        }
        catch (Exception ex)
        {
            Log.Warn($"Cabinet upgrade: {ex.Message}");
        }
    }
}