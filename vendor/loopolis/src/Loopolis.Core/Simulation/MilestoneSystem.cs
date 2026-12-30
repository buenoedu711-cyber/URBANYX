using Loopolis.Core.Grid;

namespace Loopolis.Core.Simulation;

public enum GameState { Active, Town, City, Metropolis, Loopolis, Bankrupt, Abandoned }

public record MilestoneReached(string Name, string Emoji, int PopulationRequired, int ReachedAtTick);

/// <summary>
/// Tracks game progression milestones and detects bankruptcy.
///
/// Milestones:
///   500     → Town       🥉
///   5,000   → City       🥈
///   25,000  → Metropolis 🥇
///   100,000 → Loopolis   🏆 (win condition)
///
/// Bankruptcy: negative balance AND zero population (unrecoverable)
///
/// Call Check() each tick after Budget and Population have been updated.
/// </summary>
public class MilestoneSystem
{
    private static readonly (int Population, string Name, string Emoji, GameState State)[] Milestones =
    {
        (500,     "Town",       "🥉", GameState.Town),
        (5_000,   "City",       "🥈", GameState.City),
        (25_000,  "Metropolis", "🥇", GameState.Metropolis),
        (100_000, "Loopolis",   "🏆", GameState.Loopolis),
    };

    private static readonly (int Level, int RequiredXp)[] LevelThresholds = { (1, 0), (2, 100), (3, 350), (4, 850), (5, 1850) };

    public GameState CurrentState { get; private set; } = GameState.Active;
    public List<MilestoneReached> Reached { get; } = new();
    public int ExperiencePoints { get; private set; }
    public int Level => LevelThresholds.Last(t => ExperiencePoints >= t.RequiredXp).Level;
    public int ExperienceForNextLevel => LevelThresholds.FirstOrDefault(t => t.Level == Level + 1).RequiredXp;
    public MilestoneReached? LatestMilestone => Reached.Count > 0 ? Reached[^1] : null;

    public void Check(int population, double balance, double netPerTick, int tick)
    {
        // Bankruptcy: unrecoverable — either no population with negative balance,
        // or deep debt spiral past -$10,000 (inhabited cities can also go bankrupt)
        if ((balance < 0 && population == 0) || balance < -10_000)
        {
            CurrentState = GameState.Bankrupt;
            return;
        }

        // Milestone progression (only advances, never goes back)
        foreach (var (req, name, emoji, state) in Milestones)
        {
            if (population >= req && !Reached.Any(r => r.Name == name))
            {
                Reached.Add(new MilestoneReached(name, emoji, req, tick));
                AddExperience(ExperienceRewardFor(name));
                CurrentState = state;
            }
        }
    }

    /// <summary>Forces the city into the Abandoned state (called by SimulationEngine when happiness is persistently low).</summary>
    public void Abandon() => CurrentState = GameState.Abandoned;

    /// <summary>
    /// Recovers the city from the Abandoned state back to Active (or the highest milestone reached).
    /// Called by SimulationEngine when happiness recovers sufficiently after an abandonment.
    /// </summary>
    public void RecoverFromAbandonment()
    {
        if (CurrentState != GameState.Abandoned) return;

        // Restore to the highest milestone reached, or Active if none
        CurrentState = Reached.Count > 0
            ? Milestones.Last(m => Reached.Any(r => r.Name == m.Name)).State
            : GameState.Active;
    }

    public bool IsOver => CurrentState == GameState.Bankrupt || CurrentState == GameState.Abandoned || CurrentState == GameState.Loopolis;

    public void AddExperience(int amount)
    {
        if (amount > 0) ExperiencePoints = checked(ExperiencePoints + amount);
    }

    private static int ExperienceRewardFor(string name) => name switch
    {
        "Town" => 100, "City" => 250, "Metropolis" => 500, "Loopolis" => 1000, _ => 0
    };

    // ── Save / restore ────────────────────────────────────────────────────────

    /// <summary>
    /// Restores milestone state from a save snapshot.
    /// <para>
    /// <paramref name="gameState"/> — the persisted GameState string (e.g. "City").
    ///   Parsed and applied directly, overriding the default Active state.
    /// </para>
    /// <para>
    /// <paramref name="reachedNames"/> — optional ordered list of milestone names already reached
    ///   (e.g. ["Town", "City"]). When null (older saves), the Reached list is reconstructed
    ///   from the GameState string alone (best-effort).
    /// </para>
    /// Safe to call multiple times — resets state before applying.
    /// </summary>
    public void RestoreFromSave(string gameState, string[]? reachedNames, int? experiencePoints = null)
    {
        // Reset
        CurrentState = GameState.Active;
        Reached.Clear();
        ExperiencePoints = 0;

        // Restore Reached list
        if (reachedNames != null)
        {
            foreach (var name in reachedNames)
            {
                var milestone = Milestones.FirstOrDefault(m => m.Name == name);
                if (milestone.Name != null)
                    Reached.Add(new MilestoneReached(milestone.Name, milestone.Emoji, milestone.Population, 0));
            }
        }
        else
        {
            // Older save: reconstruct Reached from GameState string
            if (Enum.TryParse<GameState>(gameState, out var gs))
            {
                foreach (var (req, name, emoji, state) in Milestones)
                {
                    // Add all milestones up to and including the current state
                    Reached.Add(new MilestoneReached(name, emoji, req, 0));
                    if (state == gs) break;
                }
            }
        }

        // Apply CurrentState from saved string
        if (Enum.TryParse<GameState>(gameState, out var parsedState))
            CurrentState = parsedState;
        ExperiencePoints = experiencePoints ?? Reached.Sum(m => ExperienceRewardFor(m.Name));
    }

    /// <summary>
    /// Returns whether a zone type is available to place given the current milestone state.
    /// Advanced types unlock through campaign levels; population thresholds remain as a backward-compatible
    /// fallback for existing callers and saves. Town = Level 2 / 500 population; City = Level 3 / 5,000.
    /// Returns (true, null) if placement is allowed, or (false, errorMessage) if blocked.
    /// </summary>
    public (bool allowed, string? error) CanPlace(ZoneType zone, int currentPopulation)
    {
        if (zone == ZoneType.NuclearPlant)
        {
            if (Level >= 2 || currentPopulation >= 500) return (true, null);
            return (false, "NuclearPlant requires Level 2 — Town milestone (500 population)");
        }

        var isCityGated = zone is ZoneType.PoliceHQ or ZoneType.FireHQ or ZoneType.Hospital;
        if (!isCityGated) return (true, null);

        if (Level >= 3 || currentPopulation >= 5_000) return (true, null);

        var zoneName = zone.ToString();
        return (false, $"{zoneName} requires Level 3 — City milestone (5,000 population)");
    }
}
