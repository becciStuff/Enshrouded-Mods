# Catalogue Explorer

Read-only extraction of Kiln's local client catalogue for mod research. Run from the repository root in Windows PowerShell 5.1:

```powershell
& '.\Tools\CatalogueExplorer\Export-KilnCatalogue.ps1'
```

Optional parameters: `-CataloguePath` and `-OutputDirectory`. The default output is `Output` beside the script. Existing CSVs with the same names are replaced. Source JSON is never modified. Nested components and recipe inputs/outputs are preserved as JSON inside CSV cells. Blank optional fields reflect missing source values. PlacementItems is the complete BuildTools subset, not a verified list of player-placeable furniture. No template matching or functionality inference is performed.

Expected counts for the supplied 22 December 2026 catalogue: items 4386, BuildTools 1687, templates 12454, recipes 2570, workshops 51. Counts may change after game updates. The script checks section counts and CSV read-back counts. Windows PowerShell execution remains to be verified locally.
