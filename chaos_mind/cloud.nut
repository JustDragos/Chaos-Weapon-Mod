::ChaosMind.CloudParticles <- null;


// Chaos Mind's own black and purple smoke (since 28 Nov); if that fails, the darkest particle set the game has.
// The names aren't documented, so try likely ones and log what exists if none match.
::ChaosMind.getCloudParticles <- function()
{
    if (::ChaosMind.CloudParticles != null)
    {
        return ::ChaosMind.CloudParticles.len() == 0 ? null : ::ChaosMind.CloudParticles;
    }

    // Its own black and purple smoke first (28 Nov, ::ChaosMind.makeChaosCloudParticles below).
    try
    {
        ::ChaosMind.CloudParticles = ::ChaosMind.makeChaosCloudParticles();
        ::logInfo("Chaos Mind: cloud uses its own black and purple smoke (brushes/chaos_mind_fx.brush).");
        return ::ChaosMind.CloudParticles;
    }
    catch (e)
    {
        ::logWarning("Chaos Mind: the cloud's own smoke couldn't be set up (" + e + "); using the game's.");
    }

    local candidates = [
        "DarkflightStartParticles",
        "DarkflightEndParticles",
        "SmokeParticles",
        "MiasmaParticles"
    ];

    foreach (name in candidates)
    {
        if (name in ::Const.Tactical)
        {
            ::logInfo("Chaos Mind: cloud uses ::Const.Tactical." + name);
            ::ChaosMind.CloudParticles = ::Const.Tactical[name];
            return ::ChaosMind.CloudParticles;
        }
    }

    local available = "";

    foreach (key, _ in ::Const.Tactical)
    {
        if (key.find("Particles") != null)
        {
            available += (available == "" ? "" : ", ") + key;
        }
    }

    ::logWarning("Chaos Mind: No cloud particles found. Available: " + (available == "" ? "none" : available));
    ::ChaosMind.CloudParticles = [];
    return null;
};

// Chaos Mind's own cloud (28 Nov, you: "can you create a custom black and purple effect for the aoe
// sword ability"): before, it borrowed the game's bat swarm (DarkflightStartParticles). Two layers per
// hex, in the game's particle format (Legends config/tactical_skill_particles.nut):
//  - smoke: a few black and deep purple wisps drift out from the hex, half see-through with gaps
//    between them like fog, swell and rise a little, then fade (about 1.5 s);
//  - sparks: violet motes burst outwards, float up and wink out.
// Art: tools/make_cloud_particles.py (effect_chaos_smoke_01-04, effect_chaos_spark_01-02).
// Chaos Circle uses the same set (chaos_mind/chaos_circle.nut).
::ChaosMind.makeChaosCloudParticles <- function()
{
    local clear = ::createColor("ffffff00");

    return [
        {
            Delay = 0,
            // Fog-like with gaps (28 Nov, "too thick": 5 puffs, half see-through), then creepier ("too
            // light. I want it to be creepy and scary"): 8 mostly black puffs, thicker, creeping slowly
            // outwards and lingering ~2.5 s.
            Quantity = 8,
            LifeTimeQuantity = 8,
            SpawnRate = 40,
            Brushes = [ "effect_chaos_smoke_01", "effect_chaos_smoke_02", "effect_chaos_smoke_03", "effect_chaos_smoke_04" ],
            Stages = [
                {
                    LifeTimeMin = 0.3, LifeTimeMax = 0.5,
                    ColorMin = clear, ColorMax = clear,
                    ScaleMin = 0.4, ScaleMax = 0.6,
                    RotationMin = -180, RotationMax = 180,
                    VelocityMin = 8, VelocityMax = 25,
                    DirectionMin = ::createVec(-1.0, -0.6), DirectionMax = ::createVec(1.0, 0.8),
                    SpawnOffsetMin = ::createVec(-55, -35), SpawnOffsetMax = ::createVec(55, 40)
                },
                {
                    LifeTimeMin = 0.9, LifeTimeMax = 1.4,
                    ColorMin = ::createColor("ffffffc0"), ColorMax = ::createColor("ffffffe6"),
                    ScaleMin = 0.8, ScaleMax = 1.1,
                    RotationMin = -20, RotationMax = 20,
                    VelocityMin = 3, VelocityMax = 12,
                    ForceMin = ::createVec(-8, 2), ForceMax = ::createVec(8, 12)
                },
                {
                    LifeTimeMin = 0.7, LifeTimeMax = 1.1,
                    ColorMin = clear, ColorMax = clear,
                    ScaleMin = 1.1, ScaleMax = 1.4,
                    RotationMin = -20, RotationMax = 20,
                    VelocityMin = 0, VelocityMax = 6,
                    ForceMin = ::createVec(-8, 5), ForceMax = ::createVec(8, 18)
                }
            ]
        },
        {
            Delay = 0,
            Quantity = 4,
            LifeTimeQuantity = 4,
            SpawnRate = 30,
            Brushes = [ "effect_chaos_spark_01", "effect_chaos_spark_02" ],
            Stages = [
                {
                    LifeTimeMin = 0.1, LifeTimeMax = 0.2,
                    ColorMin = clear, ColorMax = clear,
                    ScaleMin = 0.5, ScaleMax = 0.8,
                    RotationMin = 0, RotationMax = 0,
                    VelocityMin = 60, VelocityMax = 120,
                    DirectionMin = ::createVec(-1.0, -0.5), DirectionMax = ::createVec(1.0, 1.0),
                    SpawnOffsetMin = ::createVec(-30, -20), SpawnOffsetMax = ::createVec(30, 25)
                },
                {
                    LifeTimeMin = 0.3, LifeTimeMax = 0.6,
                    ColorMin = ::createColor("ffffffdd"), ColorMax = ::createColor("ffffffff"),
                    ScaleMin = 0.6, ScaleMax = 1.0,
                    RotationMin = 0, RotationMax = 0,
                    VelocityMin = 0, VelocityMax = 0,
                    ForceMin = ::createVec(-20, 40), ForceMax = ::createVec(20, 90)
                },
                {
                    LifeTimeMin = 0.2, LifeTimeMax = 0.3,
                    ColorMin = clear, ColorMax = clear,
                    ScaleMin = 0.3, ScaleMax = 0.5,
                    RotationMin = 0, RotationMax = 0,
                    VelocityMin = 0, VelocityMax = 0,
                    ForceMin = ::createVec(0, 40), ForceMax = ::createVec(0, 80)
                }
            ]
        }
    ];
};

// Eyes in the smoke (28 Nov evening, you: "I want it to be creepy and scary"): a pair of slanted,
// glowing violet eyes (effect_chaos_eyes_01) opens slowly in the cloud, stares, and fades. Only on a
// few hexes of each cloud (chaos_mind_effect.spawnCloud picks them: the target's and up to EyesExtra
// more), so they're a glimpse, not a crowd.
::ChaosMind.CloudEyesExtra <- 2;

::ChaosMind.getCloudEyes <- function()
{
    local clear = ::createColor("ffffff00");

    return [
        {
            Delay = 300,
            Quantity = 1,
            LifeTimeQuantity = 1,
            SpawnRate = 10,
            Brushes = [ "effect_chaos_eyes_01" ],
            Stages = [
                {
                    LifeTimeMin = 0.5, LifeTimeMax = 0.7,
                    ColorMin = clear, ColorMax = clear,
                    ScaleMin = 0.8, ScaleMax = 1.0,
                    RotationMin = 0, RotationMax = 0,
                    VelocityMin = 0, VelocityMax = 0,
                    SpawnOffsetMin = ::createVec(-20, 5), SpawnOffsetMax = ::createVec(20, 30)
                },
                {
                    LifeTimeMin = 0.8, LifeTimeMax = 1.2,
                    ColorMin = ::createColor("ffffffe6"), ColorMax = ::createColor("ffffffff"),
                    ScaleMin = 0.9, ScaleMax = 1.1,
                    RotationMin = 0, RotationMax = 0,
                    VelocityMin = 0, VelocityMax = 0
                },
                {
                    LifeTimeMin = 0.5, LifeTimeMax = 0.8,
                    ColorMin = clear, ColorMax = clear,
                    ScaleMin = 0.9, ScaleMax = 1.0,
                    RotationMin = 0, RotationMax = 0,
                    VelocityMin = 0, VelocityMax = 0
                }
            ]
        }
    ];
};
