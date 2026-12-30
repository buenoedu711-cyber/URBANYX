using Godot;
using Loopolis.Core.Buildings;
using Loopolis.Core.Grid;
using Loopolis.Core.Simulation;
using System;

namespace LoopolisGodot;

/// <summary>
/// Floating info card that appears when the player clicks on a placed building.
/// Shows detailed stats: name, size, milestone, population, happiness, power,
/// service coverage, pollution, and upgrade hint.
///
/// Positioning: 40px right of the clicked tile; flips left if it would clip the screen edge.
/// Always clamps vertically to stay within viewport bounds.
///
/// Dismiss by clicking elsewhere, clicking the same building, or pressing Escape.
/// Layer = 12 (above tooltip at 11, below policy/shortcuts/gameover panels).
/// </summary>
public partial class BuildingInfoPanel : CanvasLayer
{
    // ── Panel size hint — layout is dynamic, but we need a width for flip-logic ──
    private const float PanelWidth   = 290f;
    private const float PanelHeight  = 210f;  // approximate; actual size depends on content
    private const float TileOffset   = 40f;   // px to the right of tile world position

    // ── Colours ──────────────────────────────────────────────────────────────────
    private static readonly Color ColHeader    = new(0.95f, 0.95f, 0.95f);
    private static readonly Color ColSubtitle  = new(0.65f, 0.65f, 0.70f);
    private static readonly Color ColGood      = new(0.30f, 1.00f, 0.40f);
    private static readonly Color ColWarn      = new(1.00f, 0.75f, 0.15f);
    private static readonly Color ColBad       = new(1.00f, 0.30f, 0.30f);
    private static readonly Color ColNeutral   = new(0.80f, 0.80f, 0.80f);
    private static readonly Color ColAmber     = new(1.00f, 0.85f, 0.20f);
    private static readonly Color ColSep       = new(0.40f, 0.40f, 0.40f, 0.60f);

    // ── UI nodes ─────────────────────────────────────────────────────────────────
    private PanelContainer _panel = null!;
    private ScrollContainer _scroll = null!;
    private VBoxContainer  _vbox  = null!;

    // ── State ─────────────────────────────────────────────────────────────────────
    /// <summary>The building ID currently shown, or null when the panel is hidden.</summary>
    public string? ShownBuildingId { get; private set; }

    // ── Renovation callback ───────────────────────────────────────────────────────
    /// <summary>
    /// Fired when the player clicks the "Renovate" button on a degraded service tile.
    /// Parameters: tileX, tileY.
    /// </summary>
    public event Action<int, int>? RenovateRequested;

    // ── Friendly name lookup (same set as TileTooltip) ───────────────────────────
    private static string GetFriendlyName(string typeId) => typeId switch
    {
        "res_house_1x1"       => "Casa simples",
        "res_townhouse_2x2"   => "Sobrado",
        "res_villa_2x3"       => "Vila na floresta",
        "res_villa_3x2"       => "Forest Villa",
        "res_villa_hillside_3x3" => "Vila na encosta",
        "res_apartment_4x4"   => "Conjunto de apartamentos",
        "res_highrise_6x6"    => "Arranha-céu",
        "com_shop_1x1"        => "Loja de esquina",
        "com_strip_1x3"       => "Centro comercial",
        "com_strip_3x1"       => "Strip Mall",
        "com_shopping_3x3"    => "Shopping",
        "com_office_4x4"      => "Edifício comercial",
        "ind_factory_1x1"     => "Fábrica",
        "ind_warehouse_2x2"   => "Armazém",
        "ind_mill_2x2"        => "Serraria",
        "ind_quarry_2x2"      => "Pedreira",
        "ind_complex_4x4"     => "Complexo industrial",
        "ind_park_4x2"        => "Parque industrial",
        "ind_park_2x4"        => "Industrial Park",
        _                     => FormatTypeId(typeId),
    };

    private static Color ZoneColor(ZoneType zone) => zone switch
    {
        ZoneType.Residential => new Color(0.30f, 1.00f, 0.40f),
        ZoneType.Commercial  => new Color(0.40f, 0.60f, 1.00f),
        ZoneType.Industrial  => new Color(1.00f, 0.90f, 0.20f),
        _                    => new Color(0.80f, 0.80f, 0.80f),
    };

    private static string MilestoneLabel(GameState ms) => ms switch
    {
        GameState.Town       => "Vila",
        GameState.City       => "Cidade",
        GameState.Metropolis => "Metrópole",
        GameState.Loopolis   => "URBANYX",
        _                    => "Sempre",
    };

    // ── Manual upgrade table (mirrors ManualUpgradeSystem + TileTooltip) ─────────
    private static readonly System.Collections.Generic.Dictionary<string, (int Cost, string TargetName)> UpgradeInfo
        = new()
    {
        { "res_house_1x1",     (600,   "Townhouse")        },
        { "res_townhouse_2x2", (1_200, "Apartment Block")  },
        { "res_apartment_4x4", (3_500, "Highrise")         },
        { "com_shop_1x1",      (500,   "Strip Mall")       },
        { "com_strip_1x3",     (1_000, "Shopping Centre")  },
        { "com_strip_3x1",     (1_000, "Shopping Centre")  },
        { "com_shopping_3x3",  (2_200, "Office Tower")     },
        { "ind_factory_1x1",   (700,   "Warehouse")        },
        { "ind_warehouse_2x2", (2_000, "Industrial Park")  },
        { "ind_mill_2x2",      (1_500, "Industrial Park")  },
        { "ind_quarry_2x2",    (1_800, "Industrial Park")  },
    };

    // ── Godot lifecycle ───────────────────────────────────────────────────────────

    public override void _Ready()
    {
        Layer = 12;  // above tooltip (11), below policy/shortcuts panels (14+)

        _panel = new PanelContainer();
        _panel.Visible = false;
        _panel.MouseFilter = Control.MouseFilterEnum.Stop; // block clicks from reaching world
        _panel.AddThemeStyleboxOverride("panel", MakePanelStyle());
        AddChild(_panel);

        // Keep every detail reachable on short landscape screens instead of
        // allowing the content to extend beyond the viewport.
        _scroll = new ScrollContainer();
        _scroll.SizeFlagsHorizontal = Control.SizeFlags.ExpandFill;
        _scroll.SizeFlagsVertical = Control.SizeFlags.ExpandFill;
        _panel.AddChild(_scroll);

        _vbox = new VBoxContainer();
        _vbox.AddThemeConstantOverride("separation", 2);
        _vbox.SizeFlagsHorizontal = Control.SizeFlags.ExpandFill;
        _scroll.AddChild(_vbox);
    }

    // ── Public API ────────────────────────────────────────────────────────────────

    /// <summary>
    /// Show the panel for a building in standalone mode.
    /// If the same building is clicked again the panel is toggled closed.
    /// </summary>
    public void ShowForBuilding(
        Building building,
        CityGrid grid,
        SimulationEngine engine,
        Vector2 worldPos,       // world-space top-left corner of the anchor tile
        Vector2 screenSize,
        ServiceFatigueEntry[]? degradedServices = null)
    {
        if (ShownBuildingId == building.Id)
        {
            // Same building clicked — toggle off
            ClosePanel();
            return;
        }

        ShownBuildingId = building.Id;
        PopulatePanel(building, grid, engine, null, degradedServices);
        PositionPanel(worldPos, screenSize);
        _panel.Visible = true;
    }

    /// <summary>
    /// Show the panel for a building in viewer mode.
    /// Only basic info is shown (population, zone, power) from SharedState data.
    /// </summary>
    public void ShowForBuildingViewer(
        BuildingInfo buildingInfo,
        SharedState state,
        Vector2 worldPos,
        Vector2 screenSize)
    {
        if (ShownBuildingId == buildingInfo.Id)
        {
            ClosePanel();
            return;
        }

        ShownBuildingId = buildingInfo.Id;
        PopulatePanelViewer(buildingInfo, state, state.DegradedServices);
        PositionPanel(worldPos, screenSize);
        _panel.Visible = true;
    }

    /// <summary>Close and reset the panel.</summary>
    public void ClosePanel()
    {
        ShownBuildingId = null;
        _panel.Visible = false;
    }

    /// <summary>True when the panel is currently visible.</summary>
    public new bool IsVisible => _panel?.Visible ?? false;

    // ── Panel content — standalone mode ──────────────────────────────────────────

    private void PopulatePanel(Building building, CityGrid grid, SimulationEngine engine, SharedState? state, ServiceFatigueEntry[]? degradedServices = null)
    {
        ClearContent();

        var def         = BuildingCatalog.Find(building.TypeId);
        var anchorTile  = grid.GetTile(building.AnchorX, building.AnchorY);
        var zoneColor   = ZoneColor(building.Zone);

        // ── Title: friendly name ──────────────────────────────────────────────
        var friendlyName = GetFriendlyName(building.TypeId);
        AddLabel(friendlyName, 15, zoneColor);

        // ── Subtitle: size · milestone ────────────────────────────────────────
        var sizeStr      = $"{building.Width}×{building.Height}";
        var milestone    = def != null ? MilestoneLabel(def.MinMilestone) : "—";
        AddLabel($"{sizeStr}  ·  Requer: {milestone}", 12, ColSubtitle);

        AddSeparator();

        // ── Population (residential only) ─────────────────────────────────────
        if (building.Zone == ZoneType.Residential)
        {
            var totalPop  = 0;
            foreach (var (bx, by) in building.Tiles())
                if (grid.IsInBounds(bx, by))
                    totalPop += grid.GetTile(bx, by).Population;

            var capacity = building.MaxPopulation;
            var popColor = totalPop > capacity
                ? ColWarn                       // over-capacity — amber
                : totalPop >= capacity * 0.8
                    ? ColGood                   // 80%+ — ready to upgrade
                    : ColNeutral;
            AddRow("População", $"{totalPop} / {capacity}", popColor);
        }

        // ── Happiness ─────────────────────────────────────────────────────────
        var happiness    = (float)anchorTile.Happiness;
        var happinessStr = $"{happiness:F2}  {HappinessEmoji(happiness)}";
        var happColor    = happiness >= 0.70f ? ColGood
                         : happiness >= 0.40f ? ColWarn
                                              : ColBad;
        AddRow("Felicidade", happinessStr, happColor);

        // ── Power ─────────────────────────────────────────────────────────────
        var powerStr   = anchorTile.HasPower ? "Com energia" : "Sem energia";
        var powerColor = anchorTile.HasPower ? ColGood : ColBad;
        AddRow("Energia", (anchorTile.HasPower ? "✓ " : "✗ ") + powerStr, powerColor);

        // ── Service coverage (use city-wide aggregate from engine) ────────────
        var sc = engine.LastServiceCoverage ?? ServiceCoverageResult.Empty;

        AddSeparator();
        AddLabel("Cobertura dos serviços (cidade)", 12, ColSubtitle);

        AddServiceRow("Bombeiros",     sc.FireCoveragePercent);
        AddServiceRow("Polícia",   sc.PoliceCoveragePercent);
        AddServiceRow("Escola",   sc.SchoolCoveragePercent);
        AddServiceRow("Hospital", sc.HospitalCoveragePercent);

        // ── Pollution (industrial and nearby residential) ─────────────────────
        var pollution = (float)anchorTile.PollutionLevel;
        if (pollution > 0.01f)
        {
            AddSeparator();
            var pollPct   = (int)(pollution * 100);
            var pollColor = pollPct >= 60 ? ColBad
                          : pollPct >= 25 ? ColWarn
                                          : ColNeutral;
            AddRow("Poluição", $"{pollPct}%{(pollPct >= 25 ? " !" : "")}", pollColor);
        }

        // ── Jobs (industrial buildings) ────────────────────────────────────────
        if (building.Zone == ZoneType.Industrial)
        {
            var tileCount = building.Width * building.Height;
            var jobs = anchorTile.HasPower ? tileCount * 20 : tileCount * 2;
            AddSeparator();
            AddRow("Empregos gerados", $"~{jobs}", ColNeutral);
        }

        // ── Upgrade hint ──────────────────────────────────────────────────────
        if (UpgradeInfo.TryGetValue(building.TypeId, out var upgradeEntry))
        {
            AddSeparator();
            var canAfford = engine.Budget.Balance >= upgradeEntry.Cost;
            var upgradeColor = canAfford ? ColAmber : ColBad;
            AddLabel($"Melhoria → {upgradeEntry.TargetName}", 13, upgradeColor);
            AddLabel($"Custo: ${upgradeEntry.Cost:N0}  (tecla G e toque)", 12,
                canAfford ? new Color(0.80f, 0.70f, 0.35f) : ColBad);
        }

        // ── Service fatigue (standalone) ─────────────────────────────────────
        AddServiceFatigueSection(building.AnchorX, building.AnchorY, degradedServices, engine.Budget.Balance);
    }

    // ── Panel content — viewer mode ───────────────────────────────────────────────

    private void PopulatePanelViewer(BuildingInfo info, SharedState state, ServiceFatigueEntry[]? degradedServices = null)
    {
        ClearContent();

        if (!System.Enum.TryParse<ZoneType>(info.Zone, out var zone))
            zone = ZoneType.Empty;
        var zoneColor   = ZoneColor(zone);
        var friendlyName = GetFriendlyName(info.TypeId);

        // Title
        AddLabel(friendlyName, 15, zoneColor);
        AddLabel($"{info.Width}×{info.Height}  ·  {ZoneDisplayName(zone)}", 12, ColSubtitle);

        AddSeparator();

        // Population from building tiles in state.Tiles (sum tiles where BuildingId == info.Id)
        if (zone == ZoneType.Residential)
        {
            var totalPop = 0;
            foreach (var t in state.Tiles)
                if (t.BuildingId == info.Id)
                    totalPop += t.Population;
            var capacity = info.Width * info.Height * 50;
            var popColor = totalPop >= capacity * 0.8 ? ColGood : ColNeutral;
            AddRow("População", $"{totalPop} / {capacity}", popColor);
        }

        // Power from anchor tile
        var anchorShared = state.GetTile(info.X, info.Y);
        if (anchorShared != null)
        {
            var hasPower   = anchorShared.HasPower;
            var powerColor = hasPower ? ColGood : ColBad;
            AddRow("Energia", (hasPower ? "✓ Com energia" : "✗ Sem energia"), powerColor);

            var happiness    = anchorShared.Happiness;
            var happColor    = happiness >= 0.70f ? ColGood : happiness >= 0.40f ? ColWarn : ColBad;
            AddRow("Felicidade", $"{happiness:F2}  {HappinessEmoji(happiness)}", happColor);

            if (anchorShared.PollutionLevel > 0.01f)
            {
                AddSeparator();
                var pollPct   = (int)(anchorShared.PollutionLevel * 100);
                var pollColor = pollPct >= 60 ? ColBad : pollPct >= 25 ? ColWarn : ColNeutral;
                AddRow("Poluição", $"{pollPct}%", pollColor);
            }
        }

        AddSeparator();
        AddLabel("Estatísticas detalhadas: modo local", 11, ColSubtitle);

        // ── Service fatigue (viewer) ──────────────────────────────────────────
        AddServiceFatigueSection(info.X, info.Y, degradedServices, state.Balance);
    }

    // ── Positioning ───────────────────────────────────────────────────────────────

    /// <summary>
    /// Position the panel near a tile's world-space coordinate.
    /// worldPos should be the top-left pixel of the anchor tile (AnchorX * TileSize, AnchorY * TileSize).
    /// The camera transform maps world coordinates to screen coordinates.
    /// </summary>
    private void PositionPanel(Vector2 worldPos, Vector2 screenSize)
    {
        // worldPos is already in screen space (callers pass the transformed position).
        // Keep the detail card inside narrow mobile landscape viewports.
        var responsiveWidth = Mathf.Max(180f, Mathf.Min(PanelWidth, screenSize.X - 20f));
        var responsiveHeight = Mathf.Min(PanelHeight, Mathf.Max(140f, screenSize.Y - 20f));
        _panel.CustomMinimumSize = new Vector2(responsiveWidth, responsiveHeight);
        _scroll.CustomMinimumSize = new Vector2(
            Mathf.Max(160f, responsiveWidth - 20f),
            Mathf.Max(120f, responsiveHeight - 16f));
        var x = worldPos.X + TileOffset;
        var y = worldPos.Y;

        // Flip left if right edge would clip
        if (x + responsiveWidth > screenSize.X - 10f)
            x = worldPos.X - responsiveWidth - TileOffset;

        // On very narrow screens neither side may fit; clamp to the visible area.
        x = Mathf.Clamp(x, 10f, Mathf.Max(10f, screenSize.X - responsiveWidth - 10f));

        // Clamp vertically
        y = Mathf.Clamp(y, 10f, Mathf.Max(10f, screenSize.Y - responsiveHeight - 10f));

        _panel.Position = new Vector2(x, y);
    }

    // ── Helpers ───────────────────────────────────────────────────────────────────

    private void ClearContent()
    {
        foreach (Node child in _vbox.GetChildren())
            child.QueueFree();
    }

    private void AddLabel(string text, int fontSize, Color color)
    {
        var label = new Label();
        label.Text = text;
        label.AddThemeFontSizeOverride("font_size", fontSize);
        label.AddThemeColorOverride("font_color", color);
        _vbox.AddChild(label);
    }

    /// <summary>Adds a two-column row: left label key, right label value.</summary>
    private void AddRow(string key, string value, Color valueColor)
    {
        var hbox = new HBoxContainer();
        hbox.AddThemeConstantOverride("separation", 6);

        var keyLabel = new Label();
        keyLabel.Text = key;
        keyLabel.AddThemeFontSizeOverride("font_size", 13);
        keyLabel.AddThemeColorOverride("font_color", ColSubtitle);
        keyLabel.SizeFlagsHorizontal = Control.SizeFlags.ExpandFill;
        hbox.AddChild(keyLabel);

        var valLabel = new Label();
        valLabel.Text = value;
        valLabel.AddThemeFontSizeOverride("font_size", 13);
        valLabel.AddThemeColorOverride("font_color", valueColor);
        valLabel.HorizontalAlignment = HorizontalAlignment.Right;
        hbox.AddChild(valLabel);

        _vbox.AddChild(hbox);
    }

    private void AddServiceRow(string name, float coveragePercent)
    {
        var pct   = (int)(coveragePercent * 100);
        var color = pct >= 60 ? ColGood : pct >= 20 ? ColWarn : ColBad;
        var check = pct >= 20 ? "✓" : "✗";
        AddRow(name, $"{check} {pct}%", color);
    }

    private void AddSeparator()
    {
        var sep = new HSeparator();
        sep.AddThemeColorOverride("color", ColSep);
        _vbox.AddChild(sep);
    }

    /// <summary>
    /// Appends a service fatigue condition row (and optional Renovate button) if the
    /// anchor tile (anchorX, anchorY) appears in the degradedServices list.
    /// Shows nothing when the tile is not a tracked service tile.
    /// </summary>
    private void AddServiceFatigueSection(
        int anchorX, int anchorY,
        ServiceFatigueEntry[]? degradedServices,
        double currentBalance)
    {
        if (degradedServices == null || degradedServices.Length == 0) return;

        ServiceFatigueEntry? entry = null;
        foreach (var e in degradedServices)
        {
            if (e.X == anchorX && e.Y == anchorY)
            {
                entry = e;
                break;
            }
        }
        if (entry == null) return;

        AddSeparator();

        // Condition row
        var pct = (int)(entry.Capacity * 100);
        var condColor = entry.Capacity <= 0.40 ? ColBad
                      : entry.Capacity < 0.60  ? ColWarn
                                               : ColGood;
        AddRow("Condição", $"{pct}%", condColor);

        // Renovate button (only when NeedsRenovation is true)
        if (entry.NeedsRenovation)
        {
            const int RenovationCost = 500;
            var canAfford = currentBalance >= RenovationCost;

            var btn = new Button();
            btn.Text = $"Reformar (${RenovationCost:N0})";
            btn.AddThemeFontSizeOverride("font_size", 13);
            btn.Disabled = !canAfford;
            btn.TooltipText = canAfford
                ? "Restaurar a capacidade total deste serviço"
                : $"Saldo insuficiente (necessário: ${RenovationCost:N0})";

            // Capture for closure
            var capturedX = anchorX;
            var capturedY = anchorY;
            btn.Pressed += () => RenovateRequested?.Invoke(capturedX, capturedY);

            _vbox.AddChild(btn);
        }
    }

    private static string ZoneDisplayName(ZoneType zone) => zone switch
    {
        ZoneType.Residential => "Moradia",
        ZoneType.Commercial => "Comércio",
        ZoneType.Industrial => "Indústria",
        ZoneType.Road => "Rua",
        ZoneType.Avenue => "Avenida",
        ZoneType.Park => "Parque",
        ZoneType.Empty => "Vazio",
        _ => zone.ToString()
    };

    private static string HappinessEmoji(float h) =>
        h >= 0.80f ? "😊" : h >= 0.55f ? "😐" : h >= 0.35f ? "😟" : "😠";

    /// <summary>
    /// Fallback name formatter for unknown building TypeIds.
    /// Converts "res_townhouse_2x2" → "Townhouse 2×2".
    /// </summary>
    private static string FormatTypeId(string typeId)
    {
        var withoutPrefix = typeId;
        foreach (var prefix in new[] { "res_", "com_", "ind_" })
        {
            if (typeId.StartsWith(prefix))
            {
                withoutPrefix = typeId[prefix.Length..];
                break;
            }
        }
        var parts = withoutPrefix.Split('_');
        if (parts.Length > 1)
        {
            var last = parts[^1];
            if (last.Contains('x') && last.Length <= 5)
                parts = parts[..^1];
        }
        return string.Join(" ",
            System.Array.ConvertAll(parts,
                p => p.Length == 0 ? p : char.ToUpper(p[0]) + p[1..]));
    }

    private static StyleBoxFlat MakePanelStyle()
    {
        var style = new StyleBoxFlat();
        style.BgColor = new Color(0.05f, 0.05f, 0.08f, 0.92f);
        style.ContentMarginLeft   = 10;
        style.ContentMarginRight  = 10;
        style.ContentMarginTop    = 8;
        style.ContentMarginBottom = 8;
        style.CornerRadiusTopLeft     = 5;
        style.CornerRadiusTopRight    = 5;
        style.CornerRadiusBottomLeft  = 5;
        style.CornerRadiusBottomRight = 5;
        // Subtle border
        style.BorderColor      = new Color(0.35f, 0.35f, 0.45f, 0.70f);
        style.BorderWidthLeft  = 1;
        style.BorderWidthRight = 1;
        style.BorderWidthTop   = 1;
        style.BorderWidthBottom = 1;
        return style;
    }
}
