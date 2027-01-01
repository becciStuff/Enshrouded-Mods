using System;
using System.Linq;
using System.Threading.Tasks;
using Kiln;

namespace FunctionalEmbervale;

public sealed partial class FunctionalEmbervaleMod
{
    // POC only: ordinary carved cabinet, 24 -> 32. No inventory edits.
    private async Task CorrectCabinetUpgradeReturn(ContainerActionEvent action)
    {
        if (action.Action != ContainerActionKind.Upgrade || action.Canceled ||
            !FurnitureConfigured || !Capabilities.Is("kiln.build") ||
            !Capabilities.Is("world.tracked_writes"))
            return;

        try
        {
            var source = Content.Templates.Get(ModId + ".carved-cabinet.prop");
            var target = Content.Templates.Get(ModId + ".carved-cabinet-32.prop");
            var item = Content.Items.Get(ModId + ".carved-cabinet-32");
            var placeholder = Content.Items.Get(ModId + ".expansion-token-32");
            if (source == null || target == null || item == null || placeholder == null)
                return;

            var original = Build.Prop(action.Container);
            if (original == null || original.Template != source.Guid)
                return;

            var p = original.Position;
            const double tolerance = 0.01;
            var min = new WorldPosition(p.X - tolerance, p.Y - tolerance, p.Z - tolerance);
            var max = new WorldPosition(p.X + tolerance, p.Y + tolerance, p.Z + tolerance);

            // Refuse ambiguous locations, including a pre-existing destination.
            if (Build.Props(min, max).Any(x => x.Template == target.Guid))
                return;

            Log.Info("Cabinet return POC: observed upgrade request.");
            for (int step = 0; step < 30; step++)
            {
                await Context.Scheduler.NextTick();
                if (!World.Status.WorldLive)
                    return;

                var matches = Build.Props(min, max)
                    .Where(x => x.Template == target.Guid).ToArray();
                if (matches.Length > 1)
                {
                    Log.Warn("Cabinet return POC: ambiguous replacement; no write.");
                    return;
                }
                if (matches.Length == 0)
                    continue;

                var replacement = matches[0];
                if (replacement.ItemId != placeholder.Id)
                {
                    Log.Warn($"Cabinet return POC: unexpected item {replacement.ItemId}; expected {placeholder.Id}.");
                    return;
                }
                if (Build.Prop(original.Entity)?.Template == source.Guid)
                    continue;

                var result = await World.WriteAt(replacement.Entity, "UsedItem", 0, item.Id);
                if (result.Ok && Build.Prop(replacement.Entity)?.ItemId == item.Id)
                    Log.Info("Cabinet return POC: UsedItem corrected and verified.");
                else
                    Log.Warn($"Cabinet return POC: correction not verified: {result.Reason}");
                return;
            }
            Log.Info("Cabinet return POC: no matching replacement appeared.");
        }
        catch (Exception ex)
        {
            Log.Warn($"Cabinet return POC: {ex.Message}");
        }
    }
}
