using Godot;

namespace LoopolisGodot;

/// <summary>
/// Full-screen bankrupt overlay. Shown when GameState == "Bankrupt".
/// Sits on CanvasLayer 15 (on top of everything).
/// Emits NewGameRequested when the player wants to restart.
/// </summary>
public partial class GameOverPanel : CanvasLayer
{
    [Signal]
    public delegate void NewGameRequestedEventHandler();

    private Control   _overlay    = null!;
    private Label     _titleLabel = null!;
    private Label     _statsLabel = null!;
    private Label     _hintLabel  = null!;

    public override void _Ready()
    {
        Layer = 15;

        // Semi-transparent full-screen overlay
        _overlay = new ColorRect();
        ((ColorRect)_overlay).Color = new Color(0f, 0f, 0f, 0.72f);
        _overlay.SetAnchorsPreset(Control.LayoutPreset.FullRect);
        _overlay.Visible = false;
        _overlay.MouseFilter = Control.MouseFilterEnum.Stop; // block input to world below
        AddChild(_overlay);

        // Centered content container
        var center = new CenterContainer();
        center.SetAnchorsPreset(Control.LayoutPreset.FullRect);
        _overlay.AddChild(center);

        var vbox = new VBoxContainer();
        vbox.AddThemeConstantOverride("separation", 12);
        center.AddChild(vbox);

        // Title
        _titleLabel = new Label();
        _titleLabel.Text = "CIDADE FALIU";
        _titleLabel.HorizontalAlignment = HorizontalAlignment.Center;
        _titleLabel.AddThemeColorOverride("font_color", new Color(1f, 0.15f, 0.15f));
        _titleLabel.AddThemeFontSizeOverride("font_size", 48);
        vbox.AddChild(_titleLabel);

        // Stats summary
        _statsLabel = new Label();
        _statsLabel.Text = "";
        _statsLabel.HorizontalAlignment = HorizontalAlignment.Center;
        _statsLabel.AddThemeColorOverride("font_color", new Color(0.9f, 0.9f, 0.9f));
        _statsLabel.AddThemeFontSizeOverride("font_size", 18);
        vbox.AddChild(_statsLabel);

        // Hint
        _hintLabel = new Label();
        _hintLabel.Text = "";
        _hintLabel.HorizontalAlignment = HorizontalAlignment.Center;
        _hintLabel.AddThemeColorOverride("font_color", new Color(1f, 0.75f, 0.2f));
        _hintLabel.AddThemeFontSizeOverride("font_size", 16);
        vbox.AddChild(_hintLabel);

        // Spacer
        var spacer = new Control();
        spacer.CustomMinimumSize = new Vector2(0, 16);
        vbox.AddChild(spacer);

        // New Game button
        var newGameBtn = new Button();
        newGameBtn.Text = "Nova cidade";
        newGameBtn.CustomMinimumSize = new Vector2(180, 52);
        newGameBtn.AddThemeFontSizeOverride("font_size", 20);
        newGameBtn.Pressed += OnNewGamePressed;
        vbox.AddChild(newGameBtn);
    }

    /// <summary>Show the panel with stats from the given shared state (viewer mode).</summary>
    public void ShowBankrupt(SharedState state)
    {
        PopulateStats(state.Tick, state.Balance, state.Population);
        _overlay.Visible = true;
    }

    /// <summary>Show the panel with stats from standalone mode values.</summary>
    public void ShowBankrupt(int tick, double balance, int population)
    {
        PopulateStats(tick, balance, population);
        _overlay.Visible = true;
    }

    /// <summary>Show the abandoned panel when happiness stayed below 0.3 for 30 consecutive ticks.</summary>
    public void ShowAbandoned(int tick, int population, double happiness)
    {
        _titleLabel.Text = "CIDADE ABANDONADA";
        _titleLabel.AddThemeColorOverride("font_color", new Color(0.35f, 0.2f, 0.7f));

        _statsLabel.Text =
            $"Os moradores de {World.CityName} abandonaram a cidade.\n" +
            $"Ciclo final: {tick:N0}   |   " +
            $"População: {population:N0}   |   " +
            $"Felicidade: {(int)(happiness * 100)}%";

        _hintLabel.Text = "Construa bombeiros, polícia e escolas para manter a felicidade.";

        _overlay.Visible = true;
    }

    /// <summary>
    /// Show the win screen when the city reaches Loopolis (100k population).
    /// Different styling — gold title, celebration stats, "Play Again" button.
    /// </summary>
    public void ShowWin(int tick, int population, double balance)
    {
        // Swap overlay to a gold-tinted dark background
        ((ColorRect)_overlay).Color = new Color(0.05f, 0.04f, 0f, 0.80f);

        _titleLabel.Text = "🏆  URBANYX  🏆";
        _titleLabel.AddThemeColorOverride("font_color", new Color(1f, 0.88f, 0.10f)); // gold
        _titleLabel.AddThemeFontSizeOverride("font_size", 52);

        _statsLabel.Text =
            $"{World.CityName} se tornou uma grande metrópole!\n" +
            $"Construída em {tick:N0} ciclos   |   " +
            $"População: {population:N0}   |   Saldo: ${balance:N0}";
        _statsLabel.AddThemeColorOverride("font_color", new Color(0.95f, 0.95f, 0.85f));

        _hintLabel.Text = "Uma cidade com 100 mil habitantes. Ruas movimentadas e energia para continuar crescendo.";
        _hintLabel.AddThemeColorOverride("font_color", new Color(0.7f, 1f, 0.85f)); // teal

        _overlay.Visible = true;
    }

    public new void Hide()
    {
        _overlay.Visible = false;
    }

    // ── Private ──────────────────────────────────────────────────────────────

    private void PopulateStats(int tick, double balance, int population)
    {
        _statsLabel.Text =
            $"{World.CityName} foi à falência.\n" +
            $"Final tick: {tick:N0}   |   " +
            $"Saldo: ${balance:N0}   |   " +
            $"Population: {population:N0}";

        _hintLabel.Text = BuildHint(balance, population);
    }

    private static string BuildHint(double balance, int population)
    {
        if (balance < -10_000)
            return "Dica: construa áreas residenciais para aumentar a arrecadação e compensar a manutenção.";
        if (population == 0)
            return "Dica: conecte suas áreas a uma usina pela rede elétrica para atrair moradores.";
        return "Dica: equilibre a arrecadação com os custos de manutenção e evite construir infraestrutura em excesso.";
    }

    private void OnNewGamePressed()
    {
        _overlay.Visible = false;
        EmitSignal(SignalName.NewGameRequested);
    }
}
