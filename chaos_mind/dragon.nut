// The Red Dragon (14 Nov): a seven-hex enemy, offered as a contract at Kills blade kills.
//  - Shape: the body in the centre (chaos_mind_red_dragon: health, AI, every attack), the head on
//    one neighbouring hex, the tail on the opposite one and two wings on each side
//    (chaos_mind_red_dragon_part: hitboxes that pass every hit on to the body). The game only has
//    one-hex combatants; this is how the Lindwurm (head + tail) and the Kraken are built.
//  - One shared health pool. When the body dies, the parts go with it.
//  - Its turn (ai_chaos_mind_dragon):
//      * in the air: lands on a spot near the company where all seven hexes are free, facing the
//        most brothers, and pushes everyone next to it back one hex;
//      * every FlyEvery-th turn (5 since 28 Nov; no more take-offs at 2/3 and 1/3 health): takes off. Its
//        parts leave the board and the body turns invisible and immune to damage until it lands.
//        The body stays on its hex while in the air, so the battle never runs out of enemies;
//      * every RoarEvery-th turn: a roar, a morale check for every brother in range;
//      * otherwise (and after a roar): breathes fire in a cone in front of its head, at most once every
//        BreathEvery turns (2 since 28 Nov: never two turns in a row).
//  - It starts every battle in the air and lands on its first turn, so its footprint is always on
//    clear ground.
//  - The dragon key (Ctrl+D since 15 Nov, Mod Settings > Keybinds to change): on the world map a Red
//    Dragon party lands next to the company and attacks it. The world map only (28 Nov).
//  - Mod Settings -> Dev / Game breaking -> Red Dragon (off by default since v1.0.1) switches the
//    contract on; the key works either way; an accepted hunt goes on.
// Names come from the readable Legends copies (legend_stollwurm, legend_firefield_skill,
// legend_teleport_skill, hidden_effect, swallow whole); vanilla's own scripts are encrypted.
::ChaosMind.Dragon <- {
    Kills = 750,
    ContractPay = 3000,
    ContractDifficultyMult = 1.6,

    Script = "scripts/entity/tactical/enemies/chaos_mind_red_dragon",
    PartScript = "scripts/entity/tactical/enemies/chaos_mind_red_dragon_part",
    Brush = "bust_chaos_mind_red_dragon",
    DeadBrush = "bust_chaos_mind_red_dragon_dead",
    // Rearing up, wings spread (28 Nov, you: "in the turn before he flies, I want you to switch the photo
    // into this"): Used_photos/red_dragon_flying.jpg, cut by tools/cut_flying.py, same size and offset as
    // Brush. Shown from the start of the turn before it takes off until it's in the air.
    FlyingBrush = "bust_chaos_mind_red_dragon_flying",
    // Standing and rearing crossfade over this many milliseconds (28 Nov, you: "the animation between
    // the standing up and the normal one look way too sudden"; chaos_mind_red_dragon.showPicture).
    PictureFadeMs = 900,
    // Its portrait in the turn-order bar and tooltips (28 Nov): gfx/ui/images/chaos_mind_red_dragon.png,
    // 104x142 like the game's own, from tools/make_dragon_portrait.py.
    PortraitImage = "ui/images/chaos_mind_red_dragon.png",
    // Its figure on the world map (27 Nov, you: "can we make a custom sprite of the red dragon? use its
    // head maybe?"): the head cut from the battle sprite, tools/make_dragon_figure.py, in
    // brushes/chaos_mind_world.brush. Before, its party borrowed the Lindwurm template's figure.
    FigureBrush = "figure_chaos_mind_red_dragon",
    // Its base in battle: the game's beast base, scaled to the body (28 Nov).
    BaseBrush = "bust_base_beasts",
    // Every dragon battle is fought on the game's own mountain battlefield (28 Nov): stone tiles and
    // height levels, instead of whatever the world tile would give.
    BattleTerrain = "tactical.mountain",
    // Its own battle music (28 Nov, you: "Shadow_of_the_Wing.mp3 ... use it as background music? maybe
    // start from 0:18 and end at 2:52", for Red Dragon battles): Used_music/Shadow_of_the_Wing.mp3 cut
    // to 0:18-2:52 (2:34, 1.5 s fade in, 3 s fade out) as music/chaos_mind_red_dragon.ogg. Every dragon
    // battle plays it instead of the game's tracks (the game repeats a battle's track list).
    MusicTracks = [ "music/chaos_mind_red_dragon.ogg" ],
    // Its roar (28 Nov, you: "can you please use this sound for the dragon roar instead of the gheist"):
    // Used_music/dragon_roar.mp3, its 7.3 s of sound (the silence after cut, 0.4 s fade out), mono 16-bit
    // 44.1 kHz WAV like the game's own enemy sounds. It replaces the Lindwurm's flee cries
    // (lindwurm_flee_01/03 at 2.5x); it's about 4 dB louder than them, so it plays at 1.6x.
    RoarSound = "sounds/chaos_mind_dragon_roar.wav",
    RoarVolume = 1.6,
    // The earthquake when it lands (28 Nov, finishLanding / landingQuake): each shock starts Ms after
    // the landing, Strength is how far the camera moves (a hit on a brother is 5.0), A and B as in the
    // game's own hit shake (0.16, 0.3). One hard jolt, then three fading aftershocks. Doubled the same
    // day (you: "make it twice as strong"; it was 14, 9, 6, 3).
    LandingQuake = [
        { Ms = 0, Strength = 28.0, A = 0.16, B = 0.45 },
        { Ms = 300, Strength = 18.0, A = 0.16, B = 0.35 },
        { Ms = 600, Strength = 12.0, A = 0.16, B = 0.3 },
        { Ms = 900, Strength = 6.0, A = 0.16, B = 0.3 }
    ],
    BaseScale = 2.6,
    // The lava ground on its seven hexes while it's landed (28 Nov, tools/make_dragon_base.py,
    // brushes/chaos_mind_dragon_base.brush): one plate in the footprint's shape, centred on the body's
    // hex, drawn by the front part just before the picture. (One lava hex per piece was tried first:
    // the game drew the stone edges of each row of tiles over the lava of the pieces behind it.)
    LavaBrush = "bust_chaos_mind_red_dragon_lava",
    Name = "Red Dragon",
    PartyName = "The Red Dragon",
    Description = "A red dragon has come down from the mountains. It is drawn to the blade that devours.",

    // Battle tuning.
    FlyEvery = 5,
    RoarEvery = 3,
    // Fire breath at most once every BreathEvery of its turns (28 Nov, you: "the dragon used fire breath
    // twice in a row. make it be able to use it every 2 turns"). Before, it breathed on every turn
    // anyone stood in front of its head. The turn after a breath it only roars (if due) or does nothing.
    BreathEvery = 2,
    BreathRange = 3,
    BreathDamageMin = 40,
    // The landing slam (27 Nov, you: "the dragon's landing deals no damage"): everyone next to the
    // footprint is hit before being thrown back.
    LandingDamageMin = 25,
    LandingDamageMax = 45,
    BreathDamageMax = 70,
    // The ground fire burns until the dragon's next turn (28 Nov, you: "make the fire last only 1 turn";
    // was 2 rounds). It first ran out at the end of the round it was breathed in (BreathRounds 1), so a
    // breath on the round's last turn was gone before anyone saw it (you: "weird, it said he blew fire but
    // there is nothing on the ground"). Now everyone gets one turn with it: the dragon puts out its own
    // fire when its next turn starts (putOutFire). BreathRounds is only the game's own time-out, a safety
    // net if that turn never comes (it dies, say).
    BreathRounds = 2,
    RoarRange = 8,
    // Head directions the art can show (it faces right, or mirrored left): NE, SE, SW, NW.
    HeadDirections = [ 1, 2, 4, 5 ],

    // 0 not started, 1 hunting, 2 done (slain; it returns after Settings.getDragonRespawnDays(), 29 Nov).
    StateFlag = "ChaosMind.DragonState",
    // The day it was last slain, and how many times it has come back (DragonLair.checkRespawn).
    SlainDayFlag = "ChaosMind.DragonSlainDay",
    RespawnsFlag = "ChaosMind.DragonRespawns",
    TargetFlag = "ChaosMind.DragonTargetID",
    DeclinedDayFlag = "ChaosMind.DragonDeclinedDay",

    Town = null,
    LastTarget = null,
    LastHourChecked = -1,

    // ---- Hunt state (world map) ----

    function getState()
    {
        return ::ChaosMind.Quest.getFlag(this.StateFlag);
    }

    // Slain (at the lair or by its contract): done, and the respawn timer starts today.
    function markSlain()
    {
        ::World.Flags.set(this.StateFlag, 2);
        ::World.Flags.set(this.SlainDayFlag, ::World.getTime().Days);
    }

    // Times it has come back after being slain. A returned dragon brings no contract and no bounty.
    function getRespawns()
    {
        return ::ChaosMind.Quest.getFlag(this.RespawnsFlag);
    }

    // Days until it returns; null when it isn't slain or never returns.
    function getDaysUntilRespawn()
    {
        local days = ::ChaosMind.Settings.getDragonRespawnDays();

        if (this.getState() != 2 || days <= 0 || !::World.Flags.has(this.SlainDayFlag))
        {
            return null;
        }

        return ::Math.max(0, ::World.Flags.get(this.SlainDayFlag) + days - ::World.getTime().Days);
    }

    // Its contract is taken and not turned in yet: the return waits for that (DragonLair.checkRespawn).
    function isContractWaiting()
    {
        try
        {
            local active = ::World.Contracts.getActiveContract();
            return active != null && active.getType() == "contract.chaos_mind_dragon";
        }
        catch (e)
        {
            return false;
        }
    }

    // While slain: when it returns, for the Chaos Guide and Ctrl+F; null when it isn't slain or never
    // returns. Past the days but with its contract still to turn in, it says so (29 Nov review: it
    // said "returns in 0 days" until then).
    function getReturnText()
    {
        local days = this.getDaysUntilRespawn();

        if (days == null)
        {
            return null;
        }

        if (days == 0)
        {
            return this.isContractWaiting() ? "It returns once its contract is turned in." : "It returns today.";
        }

        return "It returns in " + days + " day" + (days == 1 ? "" : "s") + ".";
    }

    function getTarget()
    {
        local id = ::ChaosMind.Quest.getFlag(this.TargetFlag);

        if (id == 0)
        {
            return null;
        }

        local party = ::World.getEntityByID(id);
        return (party != null && party.isAlive()) ? party : null;
    }

    function isOpen()
    {
        // Always on since 28 Nov (the setting is gone); kept for one place to switch it.
        if (!::ChaosMind.Settings.isRedDragonOn())
        {
            return false;
        }

        if (this.getState() != 0 || ::World.getTime().Days <= ::ChaosMind.Quest.getFlag(this.DeclinedDayFlag))
        {
            return false;
        }

        // The contract is for the first dragon only (29 Nov: the respawn brings the dragon back, not
        // its contract).
        if (this.getRespawns() > 0)
        {
            return false;
        }

        local sword = ::ChaosMind.findSword();
        return sword != null && sword.m.Kills >= this.Kills;
    }

    function decline()
    {
        ::World.Flags.set(this.DeclinedDayFlag, ::World.getTime().Days);
    }

    function clearHunt()
    {
        ::World.Flags.set(this.StateFlag, 0);
        ::World.Flags.set(this.TargetFlag, 0);
    }

    // A dragon party's look on the world map: the head figure, no borrowed banner.
    function applyFigure( _party )
    {
        if (_party == null || !_party.isAlive())
        {
            return;
        }

        try
        {
            _party.getSprite("body").setBrush(this.FigureBrush);
        }
        catch (e)
        {
            ::logWarning("Chaos Mind: the Red Dragon's party got no figure (" + e + ").");
        }

        try
        {
            _party.getSprite("banner").Visible = false;
        }
        catch (e)
        {
        }
    }

    // Dragon parties already on the map (older saves, the dragon key): the hunted one, and any
    // dragon key party.
    function applyFigures()
    {
        local target = this.getState() == 1 ? this.getTarget() : null;

        if (target != null && !::ChaosMind.DragonLair.isLair(target))
        {
            this.applyFigure(target);
        }

        local faction = ::ChaosMind.Quest.getFaction("Beasts");

        if (faction == null)
        {
            return;
        }

        foreach (party in faction.getUnits())
        {
            if (party.getFlags().has("ChaosMind.DragonAmbush"))
            {
                this.applyFigure(party);
            }
        }
    }

    // Hourly: the dragon's party shown through the fog, and dragon parties drawn as the dragon.
    function check()
    {
        local hour = ::ChaosMind.getHour();

        if (hour == this.LastHourChecked)
        {
            return;
        }

        this.LastHourChecked = hour;

        if (this.getState() == 1)
        {
            ::ChaosMind.markTarget(this.getTarget());
        }

        try
        {
            this.trimAmbushes();
        }
        catch (e)
        {
        }

        try
        {
            this.applyFigures();
        }
        catch (e)
        {
        }
    }

    // Ctrl+F's other notices get the lair as an extra line (27 Nov: "it shows on ctrl+f"), whatever
    // they show first (The Frozen Eye, the Black Skull, The Ten).
    function withLair( _lines )
    {
        local line = null;

        try
        {
            line = ::ChaosMind.DragonLair.getLine();
        }
        catch (e)
        {
        }

        if (line != null)
        {
            ::logInfo("Chaos Mind: " + line);
            _lines.push(line);
        }

        // The Duel Of Ages too (1 Dec, you, after it was hard to find in the boss list: "can you move
        // this into the ctrl + f option?").
        local ages = null;

        try
        {
            ages = ::ChaosMind.Ages.getLine();
        }
        catch (e)
        {
        }

        if (ages != null)
        {
            ::logInfo("Chaos Mind: " + ages);
            _lines.push(ages);
        }

        return _lines;
    }

    // Ctrl+F, after the Black Skull and The Ten (chaos_mind/quest.nut, aura.nut): an old roaming
    // dragon being hunted, else the lair.
    function showDirection()
    {
        local target = this.getState() == 1 ? this.getTarget() : null;

        if (target != null && !::ChaosMind.DragonLair.isLair(target))
        {
            local text = "The Red Dragon is " + ::ChaosMind.Altar.describeLocation(target.getTile()) + ".";
            ::logInfo("Chaos Mind: " + text);
            return ::ChaosMind.Notice.toggle("The Red Dragon", this.withLair([ text ]));
        }

        local lines = this.withLair([]);

        if (lines.len() == 0)
        {
            ::ChaosMind.Notice.close();
            return false;
        }

        return ::ChaosMind.Notice.toggle("The Red Dragon", lines);
    }

    // Accepting the contract: the dragon's party near this.Town. Returns it, or null.
    function spawnTarget()
    {
        local q = ::ChaosMind.Quest;

        if (this.Town == null || !this.Town.isAlive())
        {
            ::logError("Chaos Mind: the Red Dragon has no town to start from.");
            return null;
        }

        local tile = q.findSpawnTile(this.Town);
        local faction = q.getFaction("Beasts");

        if (tile == null || faction == null)
        {
            ::logError("Chaos Mind: the Red Dragon could not spawn (" + (tile == null ? "no free tile near " + this.Town.getName() : "no beast faction") + ").");
            return null;
        }

        // The Lindwurm template gives the party its figure on the map; its troops are replaced.
        local template = ("Lindwurm" in ::Const.World.Spawn) ? ::Const.World.Spawn.Lindwurm : ::Const.World.Spawn.BanditRaiders;
        local party = faction.spawnEntity(tile, this.PartyName, false, template, 100);

        if (party == null)
        {
            ::logError("Chaos Mind: the Red Dragon's party could not be created.");
            return null;
        }

        ::World.Flags.set(this.StateFlag, 1);
        ::World.Flags.set(this.TargetFlag, party.getID());
        this.LastTarget = party;

        local steps = [
            [ "its dragon", function( _party )
            {
                _party.getTroops().clear();
                ::Const.World.Common.addTroop(_party, { Type = ::Const.World.Spawn.Troops.ChaosMindRedDragon }, true, 0);
            } ],
            [ "its look", function( _party )
            {
                _party.setDescription(this.Description);
                this.applyFigure(_party);
                ::ChaosMind.markTarget(_party);
            } ],
            [ "protection from other parties", function( _party )
            {
                _party.setAttackableByAI(false);
            } ],
            [ "a roaming order", function( _party )
            {
                local roam = ::new("scripts/ai/world/orders/roam_order");
                roam.setPivot(this.Town);
                roam.setMinRange(::ChaosMind.Quest.MinSpawnDistance);
                roam.setMaxRange(::ChaosMind.Quest.MaxSpawnDistance);
                roam.setAllTerrainAvailable();
                roam.setTerrain(::Const.World.TerrainType.Ocean, false);
                roam.setTerrain(::Const.World.TerrainType.Shore, false);
                _party.getController().addOrder(roam);
            } ]
        ];

        foreach (step in steps)
        {
            try
            {
                step[1].call(this, party);
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: the Red Dragon's party got no " + step[0] + " (" + e + ").");
            }
        }

        ::logInfo("Chaos Mind: the Red Dragon spawned " + ::ChaosMind.Altar.describeLocation(party.getTile()) + ".");
        return party;
    }

    // ---- Battle: the seven hexes ----

    // { Head, Tail, Wings = [ four directions ] } for a head direction (0 N, 1 NE, 2 SE, 3 S, 4 SW, 5 NW).
    function getLayout( _head )
    {
        local wings = [];

        for (local d = 0; d < 6; ++d)
        {
            if (d != _head && d != (_head + 3) % 6)
            {
                wings.push(d);
            }
        }

        return { Head = _head, Tail = (_head + 3) % 6, Wings = wings };
    }

    // The art faces right; heads to the west mirror it.
    function isFacingRight( _head )
    {
        return _head == 1 || _head == 2;
    }

    function isFreeTile( _tile )
    {
        if (!_tile.IsEmpty)
        {
            return false;
        }

        if ("TerrainType" in ::Const.Tactical && "Impassable" in ::Const.Tactical.TerrainType && _tile.Type == ::Const.Tactical.TerrainType.Impassable)
        {
            return false;
        }

        return true;
    }

    // Can the dragon land with its body on _center? The six hexes around must be free; the centre
    // may be the body's own hex (it stays there while in the air).
    function isFootprintFree( _center, _body )
    {
        if (!this.isFreeTile(_center) && _center.ID != _body.getTile().ID)
        {
            return false;
        }

        for (local d = 0; d < 6; ++d)
        {
            if (!_center.hasNextTile(d) || !this.isFreeTile(_center.getNextTile(d)))
            {
                return false;
            }
        }

        return true;
    }

    // Everyone the dragon fights: alive, on the map, not on its side.
    function getOpponents( _body )
    {
        local ret = [];
        local instances = ::Tactical.Entities.getAllInstances();

        foreach (faction in instances)
        {
            foreach (a in faction)
            {
                if (a != null && a.isAlive() && !a.isDying() && a.isPlacedOnMap() && !a.isAlliedWith(_body))
                {
                    ret.push(a);
                }
            }
        }

        return ret;
    }

    // Is _tile in the breath's cone: within BreathRange of the head, and straight in front of it
    // (one hex further from the body than from the head)?
    function isInCone( _center, _headTile, _tile )
    {
        local dh = _headTile.getDistanceTo(_tile);
        return dh >= 1 && dh <= this.BreathRange && _center.getDistanceTo(_tile) == dh + 1;
    }

    function getConeTiles( _center, _head )
    {
        local ret = [];

        if (!_center.hasNextTile(_head))
        {
            return ret;
        }

        local headTile = _center.getNextTile(_head);
        local r = this.BreathRange + 1;
        local cx = headTile.SquareCoords.X;
        local cy = headTile.SquareCoords.Y;

        for (local x = cx - r; x <= cx + r; ++x)
        {
            for (local y = cy - r; y <= cy + r; ++y)
            {
                if (!::Tactical.isValidTileSquare(x, y))
                {
                    continue;
                }

                local t = ::Tactical.getTileSquare(x, y);

                if (this.isInCone(_center, headTile, t))
                {
                    ret.push(t);
                }
            }
        }

        return ret;
    }

    // Where to land: { Tile, Head } near the company, or null. Scores brothers it will push away
    // (next to the footprint) and brothers in front of its head; slightly prefers short flights.
    // If no spot within 6 hexes of the company is clear, any clear spot will do: it must land.
    function chooseLanding( _body )
    {
        local opponents = this.getOpponents(_body);

        if (opponents.len() == 0)
        {
            return null;
        }

        // Its centre hex the highest of its seven first (28 Nov, you: "if the dragon sits on tiles with
        // different heights, let him sit on the highest level"): the dragon is drawn at its centre hex's
        // height, so it then stands on the highest ground under it. Only if no such spot exists anywhere
        // does it land the old way, so it never stays in the air.
        // Then (same day, you: "it looks quite bad", the dragon half hidden behind higher hexes in front
        // of it): the picture reaches down past its own hex, and the game draws hexes from back to front,
        // so a higher hex in front covers it. Best is a spot where nothing in front of it is higher
        // either; the looser rules are fallbacks so it always lands.
        // And then (you: "i told you to put him on the highest level, but the 3 tiles ... on the bottom
        // part of the dragon are part of the dragon but look as if they are the background"): the centre
        // being highest still let the hexes under its belly sit lower. Best now is a flat footprint, all
        // seven hexes at one height, with nothing higher in front.
        // Near the company beats good ground (28 Nov, you: "the dragon doesn't even load", one brother on
        // the mountain battlefield): "flat, anywhere" used to come before "less flat, within 6", and that
        // battlefield rarely has a flat spot near you, so it landed out of sight (once 14 columns from
        // its first landing), and the game doesn't draw an enemy nobody can see. Every rule is now tried
        // within 6 hexes first; anywhere on the map is the last resort.
        foreach (attempt in [ [ 6, 3 ], [ 6, 2 ], [ 6, 1 ], [ 6, 0 ], [ 99, 3 ], [ 99, 2 ], [ 99, 1 ], [ 99, 0 ] ])
        {
            local best = this.findLanding(_body, opponents, attempt[0], attempt[1]);

            if (best != null)
            {
                try
                {
                    local nearest = 99;

                    foreach (o in opponents)
                    {
                        nearest = ::Math.min(nearest, best.Tile.getDistanceTo(o.getTile()));
                    }

                    ::logInfo("Chaos Mind: the Red Dragon lands at " + best.Tile.Coords.X + "," + best.Tile.Coords.Y + ", " + nearest + " hexes from the nearest enemy (search within " + attempt[0] + ", ground rule " + attempt[1] + " of 3).");
                }
                catch (e)
                {
                }

                return best;
            }
        }

        return null;
    }

    // No hex of the footprint is higher than its centre.
    function isCenterHighest( _center )
    {
        for (local d = 0; d < 6; ++d)
        {
            if (_center.hasNextTile(d) && _center.getNextTile(d).Level > _center.Level)
            {
                return false;
            }
        }

        return true;
    }

    // The hexes in front of the footprint (below it on screen, up to two rows down): none of them
    // higher than its centre, so nothing is drawn over the dragon's picture.
    function isFrontClear( _center )
    {
        // 2 SE, 3 S, 4 SW
        foreach (d in [ 2, 3, 4 ])
        {
            if (!_center.hasNextTile(d))
            {
                continue;
            }

            local t1 = _center.getNextTile(d);

            if (t1.Level > _center.Level)
            {
                return false;
            }

            foreach (d2 in [ 2, 3, 4 ])
            {
                if (t1.hasNextTile(d2) && t1.getNextTile(d2).Level > _center.Level)
                {
                    return false;
                }
            }
        }

        return true;
    }

    // All seven hexes at the centre's height.
    function isFootprintFlat( _center )
    {
        for (local d = 0; d < 6; ++d)
        {
            if (_center.hasNextTile(d) && _center.getNextTile(d).Level != _center.Level)
            {
                return false;
            }
        }

        return true;
    }

    // _strictness: 0 any ground, 1 its centre the highest of its seven, 2 that and nothing in front
    // higher, 3 all seven at one height and nothing in front higher.
    function findLanding( _body, _opponents, _maxDistance, _strictness = 0 )
    {
        local opponents = _opponents;

        local mapSize = ::Tactical.getMapSize();
        local best = null;
        local bestScore = -9000.0;

        for (local x = 0; x < mapSize.X; ++x)
        {
            for (local y = 0; y < mapSize.Y; ++y)
            {
                if (!::Tactical.isValidTileSquare(x, y))
                {
                    continue;
                }

                local center = ::Tactical.getTileSquare(x, y);
                local nearest = 99;

                foreach (o in opponents)
                {
                    nearest = ::Math.min(nearest, center.getDistanceTo(o.getTile()));
                }

                if (nearest < 2 || nearest > _maxDistance || !this.isFootprintFree(center, _body))
                {
                    continue;
                }

                if (_strictness >= 1 && !this.isCenterHighest(center))
                {
                    continue;
                }

                if (_strictness >= 2 && !this.isFrontClear(center))
                {
                    continue;
                }

                if (_strictness >= 3 && !this.isFootprintFlat(center))
                {
                    continue;
                }

                local score = 0.0;

                foreach (o in opponents)
                {
                    local d = center.getDistanceTo(o.getTile());

                    if (d == 2)
                    {
                        score += 3.0;
                    }
                    else if (d <= 4)
                    {
                        score += 1.0;
                    }
                }

                local head = this.HeadDirections[0];
                local headScore = -1;

                foreach (dir in this.HeadDirections)
                {
                    local headTile = center.getNextTile(dir);
                    local n = 0;

                    foreach (o in opponents)
                    {
                        if (this.isInCone(center, headTile, o.getTile()))
                        {
                            ++n;
                        }
                    }

                    if (n > headScore)
                    {
                        headScore = n;
                        head = dir;
                    }
                }

                score += headScore * 2.0 - nearest * 0.25 + ::Math.rand(0, 10) * 0.01;

                if (score > bestScore)
                {
                    bestScore = score;
                    best = { Tile = center, Head = head };
                }
            }
        }

        return best;
    }

    // ---- Battle: actions ----

    function log( _text )
    {
        try
        {
            ::Tactical.EventLog.log(_text);
        }
        catch (e)
        {
        }
    }

    function getColorizedName( _body )
    {
        try
        {
            return ::Const.UI.getColorizedEntityName(_body);
        }
        catch (e)
        {
            return this.Name;
        }
    }

    function playSound( _body, _sounds, _volume = 1.5 )
    {
        try
        {
            ::Sound.play(_sounds[::Math.rand(0, _sounds.len() - 1)], ::Const.Sound.Volume.Actor * _volume, _body.getPos());
        }
        catch (e)
        {
        }
    }

    // Takes off: the parts leave the board; the body turns invisible and can't be hurt.
    // In the air first, then the parts go (28 Nov, you: "in the 5th turn we have the standing up dragon.
    // for a split second, it goes back to the normal one and then flies. I want it to disappear
    // standing"): removing the parts handed the picture back to the body, which drew the standing one
    // (it's no longer the turn before take-off) until the airborne effect hid it. IsTakingOff counts as
    // in the air at once, even if the game adds the effect a moment later, so the rearing picture is
    // the last thing seen. It lands standing as before.
    function takeOff( _body )
    {
        _body.m.IsTakingOff = true;
        ::ChaosMind.Dragon.makeAirborne(_body);
        _body.removeParts();
        this.log(this.getColorizedName(_body) + " beats its wings and rises into the sky!");
        this.playSound(_body, [ "sounds/enemies/lindwurm_idle_01.wav", "sounds/enemies/lindwurm_idle_05.wav" ], 2.0);
    }

    function makeAirborne( _body )
    {
        if (!_body.getSkills().hasSkill("effects.chaos_mind_dragon_airborne"))
        {
            _body.getSkills().add(::new("scripts/skills/effects/chaos_mind_dragon_airborne_effect"));
        }
    }

    // Lands at _choice ({ Tile, Head }) once the body stands on _choice.Tile: the parts come
    // back, the body shows, and everyone next to the dragon is pushed back a hex.
    function finishLanding( _body, _choice )
    {
        _body.m.IsTakingOff = false;
        _body.setHeadDirection(_choice.Head);
        _body.getSkills().removeByID("effects.chaos_mind_dragon_airborne");
        _body.spawnParts();
        this.log(this.getColorizedName(_body) + " lands with a crash that shakes the ground!");
        this.playSound(_body, [ "sounds/enemies/lindwurm_death_01.wav", "sounds/enemies/lindwurm_hurt_02.wav" ], 2.0);

        this.landingQuake(_body);
        this.pushAway(_body, _body.getTile());
    }

    // The camera shakes like an earthquake when it lands (28 Nov, you: "is there a way to make the
    // screen shake when the dragon lands? like an earthquake"): one hard jolt, then aftershocks that
    // fade, LandingQuake below. The game's shake is camera.quake(from, to, strength, a, b) with two
    // units, shaking along the line between them (its own hit shake is 5.0, 0.16, 0.3); from the body to
    // its front part is straight down the screen, like a weight hitting the ground. (Before this the
    // landing called quake(tile, 1.0), which isn't the game's form; the error was swallowed, so
    // nothing shook.)
    function landingQuake( _body )
    {
        // getFrontPart checks the wing is still there (29 Nov review: m.FrontPart is a WeakTableRef). The
        // aftershocks fire 300-900 ms later, so the target is kept as a WeakTableRef that shakeCamera
        // checks again.
        local to = _body.getFrontPart();

        if (to != null && !to.isPlacedOnMap())
        {
            to = null;
        }

        if (to == null)
        {
            foreach (a in this.getOpponents(_body))
            {
                to = ::WeakTableRef(a);
                break;
            }
        }

        if (to == null)
        {
            return;
        }

        foreach (shock in this.LandingQuake)
        {
            local s = shock;

            if (s.Ms == 0)
            {
                this.shakeCamera(_body, to, s);
                continue;
            }

            try
            {
                ::Time.scheduleEvent(::TimeUnit.Virtual, s.Ms, function( _data )
                {
                    ::ChaosMind.Dragon.shakeCamera(_data.From, _data.To, _data.Shock);
                }, { From = _body, To = to, Shock = s });
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: the Red Dragon's landing aftershock couldn't be timed (" + e + ").");
                return;
            }
        }
    }

    function shakeCamera( _from, _to, _shock )
    {
        if (_to == null || _to.isNull() || !_from.isAlive() || !_from.isPlacedOnMap() || !_to.isAlive() || !_to.isPlacedOnMap())
        {
            return;
        }

        try
        {
            ::Tactical.getCamera().quake(_from, _to, _shock.Strength, _shock.A, _shock.B);
        }
        catch (e)
        {
            ::logWarning("Chaos Mind: the Red Dragon's landing couldn't shake the camera (" + e + ").");
        }
    }

    // Everyone on a hex next to the footprint (two hexes from the body) goes one hex further out.
    function pushAway( _body, _center )
    {
        // Hexes already promised to someone pushed this landing (the moves take a moment).
        local claimed = {};

        foreach (a in this.getOpponents(_body))
        {
            local from = a.getTile();

            if (_center.getDistanceTo(from) != 2)
            {
                continue;
            }

            // The slam lands first; whoever it kills isn't thrown anywhere.
            try
            {
                this.slam(_body, a);
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: the Red Dragon's landing couldn't hurt " + a.getName() + " (" + e + ").");
            }

            if (!a.isAlive() || a.isDying() || !a.isPlacedOnMap())
            {
                continue;
            }

            local dest = null;
            local dir = _center.getDirectionTo(from);

            foreach (d in [ dir, (dir + 1) % 6, (dir + 5) % 6 ])
            {
                if (!from.hasNextTile(d))
                {
                    continue;
                }

                local t = from.getNextTile(d);

                if (_center.getDistanceTo(t) == 3 && t.IsEmpty && !(t.ID in claimed) && ::Math.abs(t.Level - from.Level) <= 1)
                {
                    dest = t;
                    break;
                }
            }

            if (dest == null)
            {
                continue;
            }

            claimed[dest.ID] <- true;

            try
            {
                if ("MovementType" in ::Const.Tactical)
                {
                    a.setCurrentMovementType(::Const.Tactical.MovementType.Involuntary);
                }
            }
            catch (e)
            {
            }

            try
            {
                ::Tactical.getNavigator().teleport(a, dest, null, null, true);
                this.log(::Const.UI.getColorizedEntityName(a) + " is thrown back by the dragon's landing");
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: the Red Dragon couldn't push " + a.getName() + " back (" + e + ").");
            }
        }
    }

    // The landing's blow on one opponent next to the footprint: crushing damage, half of it against
    // armor first like any heavy blow, a fifth past armor, blunt injuries possible.
    function slam( _body, _target )
    {
        local damage = ::Math.rand(this.LandingDamageMin, this.LandingDamageMax);
        local hitInfo = clone ::Const.Tactical.HitInfo;
        hitInfo.DamageRegular = damage;
        hitInfo.DamageArmor = damage;
        hitInfo.DamageDirect = 0.2;
        hitInfo.BodyPart = ::Const.BodyPart.Body;
        hitInfo.BodyDamageMult = 1.0;
        hitInfo.FatalityChanceMult = 0.0;

        if ("BluntBody" in ::Const.Injury)
        {
            hitInfo.Injuries = ::Const.Injury.BluntBody;
        }

        this.log(::Const.UI.getColorizedEntityName(_target) + " is struck by the dragon's landing (" + damage + ")");
        _target.onDamageReceived(_body, null, hitInfo);
    }

    // A morale check for every opponent within RoarRange, harder up close.
    function roar( _body )
    {
        local here = _body.getTile();
        this.log(this.getColorizedName(_body) + " roars, and the air itself trembles!");
        this.playSound(_body, [ this.RoarSound ], this.RoarVolume);
        // Fog rolls in from the screen's edges (28 Nov, chaos_mind/screen_fx.nut).
        ::ChaosMind.ScreenFx.fog();

        foreach (a in this.getOpponents(_body))
        {
            local d = here.getDistanceTo(a.getTile());

            if (d > this.RoarRange)
            {
                continue;
            }

            try
            {
                a.checkMorale(-1, -10 + d * 2, ::Const.MoraleCheckType.MentalAttack);

                if (d <= 3 && a.isAlive() && !a.isDying())
                {
                    a.checkMorale(-1, 0, ::Const.MoraleCheckType.MentalAttack);
                }
            }
            catch (e)
            {
            }
        }
    }

    // Opponents in front of the head right now.
    function countInCone( _body )
    {
        local center = _body.getTile();

        if (!center.hasNextTile(_body.getHeadDirection()))
        {
            return 0;
        }

        local headTile = center.getNextTile(_body.getHeadDirection());
        local n = 0;

        foreach (a in this.getOpponents(_body))
        {
            if (this.isInCone(center, headTile, a.getTile()))
            {
                ++n;
            }
        }

        return n;
    }

    // Fire in the cone: every opponent there is burned, and the ground burns for BreathRounds.
    function breathe( _body )
    {
        local tiles = this.getConeTiles(_body.getTile(), _body.getHeadDirection());
        this.log(this.getColorizedName(_body) + " breathes a torrent of fire!");
        // The screen's margins burn while a brother stands in it (28 Nov, chaos_mind/screen_fx.nut).
        ::ChaosMind.ScreenFx.watch();
        this.playSound(_body, [ "sounds/combat/dlc6/fire_pot_01.wav", "sounds/combat/dlc6/fire_pot_02.wav" ], 2.0);

        foreach (t in tiles)
        {
            this.setOnFire(_body, t);

            if (!t.IsOccupiedByActor)
            {
                continue;
            }

            local e = t.getEntity();

            if (e == null || !e.isAlive() || e.isDying() || e.isAlliedWith(_body))
            {
                continue;
            }

            this.burn(_body, e);
        }
    }

    function setOnFire( _body, _tile )
    {
        // Lava already burns for the whole battle; fire on top would replace it and run out after
        // BreathRounds (chaos_mind/dragon_ground.nut).
        if (::ChaosMind.DragonGround.isLava(_tile))
        {
            return;
        }

        try
        {
            local p = {
                Type = "fire",
                Tooltip = "Dragonfire burns here",
                IsPositive = false,
                IsAppliedAtRoundStart = false,
                IsAppliedAtTurnEnd = true,
                IsAppliedOnMovement = false,
                IsAppliedOnEnter = false,
                IsByPlayer = false,
                Timeout = ::Time.getRound() + this.BreathRounds,
                ChaosMindDragonFire = true,
                Callback = ::Const.Tactical.Common.onApplyFire,
                function Applicable( _a )
                {
                    return true;
                }
            };

            if (_tile.Properties.Effect != null && _tile.Properties.Effect.Type == "fire")
            {
                _tile.Properties.Effect.Timeout = ::Time.getRound() + this.BreathRounds;
                return;
            }

            _tile.Properties.Effect = clone p;
            local particles = [];

            foreach (fp in ::Const.Tactical.FireParticles)
            {
                particles.push(::Tactical.spawnParticleEffect(true, fp.Brushes, _tile, fp.Delay, fp.Quantity, fp.LifeTimeQuantity, fp.SpawnRate, fp.Stages));
            }

            ::Tactical.Entities.addTileEffect(_tile, _tile.Properties.Effect, particles);
            _body.m.FireTiles.push(_tile);
        }
        catch (e)
        {
            if (!this.FireWarned)
            {
                this.FireWarned = true;
                ::logWarning("Chaos Mind: the Red Dragon's fire couldn't be put on the ground (" + e + ").");
            }
        }
    }

    FireWarned = false,

    // Who can reach it (28 Nov, you: "it won't let me hit his wing right now. I am hovering over there
    // and it makes an X there"): at the start of each of its turns, every brother's hex and height, and
    // the nearest of its seven hexes with its height, so a refused attack can be traced in log.html.
    // An attack needs the brother next to one of the seven (distance 1).
    function logReach( _body )
    {
        if (_body.isAirborne() || !_body.isPlacedOnMap())
        {
            return;
        }

        local pieces = [ _body ];

        foreach (p in _body.m.Parts)
        {
            if (p != null && !p.isNull() && p.isAlive() && p.isPlacedOnMap())
            {
                pieces.push(p);
            }
        }

        foreach (a in this.getOpponents(_body))
        {
            local t = a.getTile();
            local best = null;
            local bestD = 99;

            foreach (p in pieces)
            {
                local d = t.getDistanceTo(p.getTile());

                if (d < bestD)
                {
                    bestD = d;
                    best = p;
                }
            }

            if (best != null)
            {
                local bt = best.getTile();
                ::logInfo("Chaos Mind: " + a.getName() + " at " + t.Coords.X + "," + t.Coords.Y + " (height " + t.Level + ") is " + bestD + " hex(es) from the dragon's nearest piece, " + best.getName() + " at " + bt.Coords.X + "," + bt.Coords.Y + " (height " + bt.Level + ")" + (bestD == 1 ? "; within reach." : "; not next to it, so no melee attack."));
            }
        }
    }

    // At the start of its turn, the fire it breathed last time goes out (only its own: fire that was
    // there before, or someone else's since, is left alone).
    function putOutFire( _body )
    {
        local tiles = _body.m.FireTiles;
        _body.m.FireTiles = [];

        foreach (t in tiles)
        {
            local fx = t.Properties.Effect;

            if (fx != null && ("ChaosMindDragonFire" in fx) && fx.ChaosMindDragonFire)
            {
                ::Tactical.Entities.removeTileEffect(t);
            }
        }
    }

    function burn( _body, _target )
    {
        local props = _target.getCurrentProperties();

        if ("IsImmuneToFire" in props && props.IsImmuneToFire)
        {
            return;
        }

        local damage = ::Math.rand(this.BreathDamageMin, this.BreathDamageMax);
        local fireMult = ("DamageReceivedFireMult" in props) ? props.DamageReceivedFireMult : 1.0;
        local hitInfo = clone ::Const.Tactical.HitInfo;
        hitInfo.DamageRegular = damage * fireMult;
        hitInfo.DamageArmor = damage;
        hitInfo.DamageDirect = 0.25;
        hitInfo.BodyPart = ::Const.BodyPart.Body;
        hitInfo.BodyDamageMult = 1.0;
        hitInfo.FatalityChanceMult = 0.0;

        if ("Burning" in ::Const.Injury)
        {
            hitInfo.Injuries = ::Const.Injury.Burning;
        }

        _target.onDamageReceived(_body, null, hitInfo);
    }

    // ---- The dragon key ----

    // The dragon key (Ctrl+D by default; 15 Nov: "when pressing the keybind I want to be
    // attacked by the dragon"). On the world map a Red Dragon party lands next to the company and
    // comes for it; nothing in battle (28 Nov). Pressing the key is the opt-in, so it works with the
    // Red Dragon setting off too (that setting is for the contract). Every press is logged.
    // ---- One dragon at a time (27 Nov, you: "can you limit the ammount of dragons that can be spawned
    // to one at a time? i accidentally spawned 28"; a battle with four of them then crashed) ----

    // Dragon-key parties on the world map.
    function getAmbushParties()
    {
        local ret = [];
        local faction = ::ChaosMind.Quest.getFaction("Beasts");

        if (faction == null)
        {
            return ret;
        }

        foreach (party in faction.getUnits())
        {
            if (party.isAlive() && party.getFlags().has("ChaosMind.DragonAmbush"))
            {
                ret.push(party);
            }
        }

        return ret;
    }

    // Saves from before the limit may hold many: the one nearest the company stays, the rest go.
    function trimAmbushes()
    {
        local parties = this.getAmbushParties();

        if (parties.len() <= 1)
        {
            return;
        }

        local here = ::World.State.getPlayer().getTile();
        parties.sort(@(a, b) a.getTile().getDistanceTo(here) <=> b.getTile().getDistanceTo(here));

        for (local i = 1; i < parties.len(); ++i)
        {
            try
            {
                parties[i].die();
            }
            catch (e)
            {
            }
        }

        ::logInfo("Chaos Mind: " + (parties.len() - 1) + " extra Red Dragon(s) removed from the map; one at a time.");
    }

    // The dragon key and the Summon button: the world map only (28 Nov, you: "there is no ctrl+d mid
    // fight. we only can spawn the dragon on the map"). In a battle the key is passed on to the game.
    function onTestKey()
    {
        if (::Tactical.isActive())
        {
            return false;
        }

        ::logInfo("Chaos Mind: the Red Dragon key was pressed (world map).");

        if (!::ChaosMind.Settings.canSpawnDragon())
        {
            this.saySpawningOff();
            return true;
        }

        return this.onWorldKey();
    }

    // Mod Settings -> Mod specific (Dev / Game breaking until 29 Nov) -> "Summon the Red Dragon" (15 Nov, after Ctrl+D also
    // never reached the mod). The button is pressed with the settings screen open, so the summon
    // waits: a real-time poll every PollMs lands it on the world map (it attacks the company) once no
    // menu is open; pressed during a battle, it waits for the world map. Gives up after PollTries.
    SummonPending = false,
    SummonTries = 0,
    PollMs = 250,
    PollTries = 480,

    // Ctrl+D and the Summon button while "Can spawn dragon (dev purpose)" is off (28 Nov).
    function saySpawningOff()
    {
        ::logInfo("Chaos Mind: no dragon summoned; \"Can spawn dragon (dev purpose)\" is off in Mod Settings.");
        ::ChaosMind.Notice.toggle("The Red Dragon", [ "Spawning a dragon is switched off.", "Mod Settings > Chaos Mind > Mod specific > Can spawn dragon (dev purpose)." ]);
    }

    function requestSummon()
    {
        if (this.SummonPending)
        {
            return;
        }

        if (!::ChaosMind.Settings.canSpawnDragon())
        {
            this.saySpawningOff();
            return;
        }

        this.SummonPending = true;
        this.SummonTries = 0;
        ::logInfo("Chaos Mind: Red Dragon summoned from Mod Settings; it comes once the menus are closed.");
        this.scheduleSummonPoll();
    }

    function scheduleSummonPoll()
    {
        try
        {
            ::Time.scheduleEvent(::TimeUnit.Real, this.PollMs, function( _data )
            {
                ::ChaosMind.Dragon.pollSummon();
            }, null);
        }
        catch (e)
        {
            this.SummonPending = false;
            ::logError("Chaos Mind: the Red Dragon summon could not wait for the menus (" + e + ").");
        }
    }

    function isClearToSummon()
    {
        if (::Tactical.isActive())
        {
            return false;
        }

        local w = ::World.State;
        return w != null && w.getPlayer() != null && !w.m.MenuStack.hasBacksteps()
            && !w.m.EventScreen.isVisible() && !w.m.EventScreen.isAnimating();
    }

    function pollSummon()
    {
        if (!this.SummonPending)
        {
            return;
        }

        this.SummonTries += 1;
        local clear = false;

        try
        {
            clear = this.isClearToSummon();
        }
        catch (e)
        {
        }

        if (clear)
        {
            this.SummonPending = false;
            this.onTestKey();
            return;
        }

        if (this.SummonTries >= this.PollTries)
        {
            this.SummonPending = false;
            ::logInfo("Chaos Mind: Red Dragon summon given up; no campaign map or battle came up within two minutes.");
            return;
        }

        this.scheduleSummonPoll();
    }

    // World map: a Red Dragon party right next to the company. The game's own party AI makes it
    // attack ("You are being attacked"); a notice says so, and if it hesitates the player can click
    // it to fight. Not a contract target: no pay, nothing in the contract flags.
    function onWorldKey()
    {
        local lines;

        try
        {
            local state = ::World.State;

            if (state == null || state.getPlayer() == null)
            {
                return false;
            }

            if (state.m.EventScreen.isVisible() || state.m.MenuStack.hasBacksteps())
            {
                ::logInfo("Chaos Mind: no Red Dragon ambush, a window or town screen is open.");
                return false;
            }

            if (this.getAmbushParties().len() > 0)
            {
                ::logInfo("Chaos Mind: no second Red Dragon, one is already on the map.");
                ::ChaosMind.Notice.close();
                ::ChaosMind.Notice.toggle("The Red Dragon", [ "A Red Dragon is already coming for your company. Only one at a time." ]);
                return true;
            }

            // No window when it lands (15 Nov, "remove the pop up for now"): the game's own
            // "you are being attacked" screen follows. Failures still say why.
            if (this.spawnAmbush() != null)
            {
                return true;
            }

            lines = [ "No Red Dragon could land here: no free tile next to your company.", "Move off the mountains or the coast and try again." ];
        }
        catch (e)
        {
            ::logError("Chaos Mind: the Red Dragon ambush failed (" + e + ").");
            lines = [ "The Red Dragon could not land (see log.html)." ];
        }

        ::ChaosMind.Notice.close();
        ::ChaosMind.Notice.toggle("The Red Dragon", lines);
        return true;
    }

    // A free, walkable world tile 1 to 3 tiles from _from, nearest first.
    function findAmbushTile( _from )
    {
        local t = ::Const.World.TerrainType;

        for (local d = 1; d <= 3; ++d)
        {
            for (local dx = -d; dx <= d; ++dx)
            {
                for (local dy = -d; dy <= d; ++dy)
                {
                    local x = _from.SquareCoords.X + dx;
                    local y = _from.SquareCoords.Y + dy;

                    if (!::World.isValidTileSquare(x, y))
                    {
                        continue;
                    }

                    local tile = ::World.getTileSquare(x, y);

                    if (tile.getDistanceTo(_from) != d || tile.IsOccupied || tile.Type == t.Ocean || tile.Type == t.Shore || tile.Type == t.Mountains)
                    {
                        continue;
                    }

                    return tile;
                }
            }
        }

        return null;
    }

    function spawnAmbush()
    {
        local player = ::World.State.getPlayer();
        local tile = this.findAmbushTile(player.getTile());
        local faction = ::ChaosMind.Quest.getFaction("Beasts");

        if (tile == null || faction == null)
        {
            ::logWarning("Chaos Mind: no Red Dragon ambush (" + (tile == null ? "no free tile next to the company" : "no beast faction") + ").");
            return null;
        }

        local template = ("Lindwurm" in ::Const.World.Spawn) ? ::Const.World.Spawn.Lindwurm : ::Const.World.Spawn.BanditRaiders;
        local party = faction.spawnEntity(tile, this.PartyName, false, template, 100);

        if (party == null)
        {
            ::logError("Chaos Mind: the Red Dragon ambush party could not be created.");
            return null;
        }

        local steps = [
            [ "its dragon", function( _party )
            {
                _party.getTroops().clear();
                ::Const.World.Common.addTroop(_party, { Type = ::Const.World.Spawn.Troops.ChaosMindRedDragon }, true, 0);
            } ],
            [ "its look", function( _party )
            {
                _party.setDescription(this.Description);
                this.applyFigure(_party);
                _party.getFlags().set("ChaosMind.DragonAmbush", true);
                ::ChaosMind.markTarget(_party);
            } ],
            [ "protection from other parties", function( _party )
            {
                _party.setAttackableByAI(false);
            } ]
        ];

        foreach (step in steps)
        {
            try
            {
                step[1].call(this, party);
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: the Red Dragon ambush got no " + step[0] + " (" + e + ").");
            }
        }

        ::logInfo("Chaos Mind: a Red Dragon lands " + tile.getDistanceTo(player.getTile()) + " tile(s) from the company to attack it (dragon key).");
        return party;
    }

};

// ---- Registration: entity type, stats, troop, AI ids ----

::ChaosMind.Dragon.EntityType <- (function()
{
    local id = ::Const.EntityIcon.len();
    // Its own round icon (29 Nov, you: "can we also the change the red dragon's icon from a lindwurm to his?"):
    // gfx/ui/orientation/chaos_mind_red_dragon_orientation.png (tools/make_dragon_orientation.py), shown at the
    // screen's edge for an out-of-view dragon and wherever the game lists it by type. Was the Lindwurm's.
    ::Const.EntityIcon.push("chaos_mind_red_dragon_orientation");
    ::Const.Strings.EntityName.push(::ChaosMind.Dragon.Name);

    if ("EntityNamePlural" in ::Const.Strings)
    {
        while (::Const.Strings.EntityNamePlural.len() < id)
        {
            ::Const.Strings.EntityNamePlural.push(::Const.Strings.EntityName[::Const.Strings.EntityNamePlural.len()]);
        }

        ::Const.Strings.EntityNamePlural.push("Red Dragons");
    }

    if ("EntityFaction" in ::Const)
    {
        ::Const.EntityFaction.push(::Const.FactionType.Beasts);
    }

    return id;
})();
::Const.EntityType.ChaosMindRedDragon <- ::ChaosMind.Dragon.EntityType;

::Const.Tactical.Actor.ChaosMindRedDragon <- {
    XP = 5000,
    ActionPoints = 12,
    Hitpoints = 2000,
    Bravery = 300,
    Stamina = 500,
    MeleeSkill = 80,
    RangedSkill = 80,
    MeleeDefense = 10,
    RangedDefense = 10,
    Initiative = 90,
    FatigueEffectMult = 0.0,
    MoraleEffectMult = 0.0,
    FatigueRecoveryRate = 50,
    Armor = [
        400,
        400
    ]
};

::Const.World.Spawn.Troops.ChaosMindRedDragon <- {
    ID = ::Const.EntityType.ChaosMindRedDragon,
    Variant = 0,
    Strength = 400,
    Cost = 400,
    Row = 1,
    Script = ::ChaosMind.Dragon.Script
};

::Const.AI.Agent.ID.ChaosMindRedDragon <- "agent.chaos_mind_red_dragon";
::Const.AI.Agent.ID.ChaosMindRedDragonPart <- "agent.chaos_mind_red_dragon_part";
::Const.AI.Behavior.ID.ChaosMindDragon <- ::Const.AI.Behavior.ID.COUNT;
::Const.AI.Behavior.ID.COUNT = ::Const.AI.Behavior.ID.COUNT + 1;

if ("Name" in ::Const.AI.Behavior)
{
    ::Const.AI.Behavior.Name.push("ChaosMindDragon");
}

::Const.AI.Behavior.Order.ChaosMindDragon <- 1;
::Const.AI.Behavior.Score.ChaosMindDragon <- 5000;

::ChaosMind.addWorldCheck("Red Dragon check", function()
{
    ::ChaosMind.Dragon.check();
});

// 15 Nov: Ctrl+D under a new ID. The game never delivered Shift to the mod: Ctrl+Shift+B pressed
// on the world map arrived as Ctrl+B (the boss list opened), and no Ctrl+Shift combo ever fired.
// The new ID also drops the old saved binding, which kept a Shift combo.
::ChaosMind.Mod.Keybinds.addSQKeybind(
    "redDragonKey",
    "ctrl+d",
    // World map only (28 Nov): there it sends a Red Dragon at the company.
    ::MSU.Key.State.World,
    function()
    {
        return ::ChaosMind.Dragon.onTestKey();
    },
    "Red Dragon: attack my company on the world map (experimental)",
    // On the key going down (MSU's default is on release, which misses if Ctrl or Shift is let go
    // before D).
    ::MSU.Key.KeyState.Press
);

// The Summon Red Dragon button (15 Nov) is added in chaos_mind/settings.nut, under Can spawn dragon
// (29 Nov: added here, after the settings file, it landed last on the tab, under Experimental).

// World map diagnostics (15 Nov): D pressed with Ctrl held is logged with the keys MSU saw held,
// and the first time the map runs the dragon key's binding is logged, so a Ctrl+D that does
// nothing shows why.
::ChaosMind.HooksMod.hook("scripts/states/world_state", function(q)
{
    if (!q.contains("onKeyInput", true))
    {
        return;
    }

    q.onKeyInput = @(__original) function( _key )
    {
        try
        {
            local map = ::MSU.Key.KeyMapSQ;
            local code = _key.getKey().tostring();

            if (code in map && map[code] == "d" && _key.getState() == 1)
            {
                local held = [];

                foreach (k, _ in ::MSU.System.Keybinds.PressedKeys)
                {
                    if (k != "d")
                    {
                        held.push(k);
                    }
                }

                if (held.find("ctrl") != null)
                {
                    held.sort();
                    ::logInfo("Chaos Mind: key D pressed on the world map with " + held.reduce(@(a, b) a + "+" + b) + " held; the dragon key is " + ::ChaosMind.getHotkey("redDragonKey", "?") + ".");
                }
            }
        }
        catch (e)
        {
        }

        return __original(_key);
    }
});

::ChaosMind.Dragon.KeyLogged <- false;
::ChaosMind.addWorldCheck("Red Dragon key log", function()
{
    if (!::ChaosMind.Dragon.KeyLogged)
    {
        ::ChaosMind.Dragon.KeyLogged = true;
        ::logInfo("Chaos Mind: the Red Dragon key is " + ::ChaosMind.getHotkey("redDragonKey", "not bound") + " (world map).");
    }
});

// Diagnostics (14 Nov): in battle, D pressed with Ctrl or Shift held is logged with the keys MSU
// saw held, so a missed Ctrl+Shift+D shows why. Runs before MSU's own handling and changes nothing.
::ChaosMind.HooksMod.hook("scripts/states/tactical_state", function(q)
{
    if (!q.contains("onKeyInput", true))
    {
        return;
    }

    q.onKeyInput = @(__original) function( _key )
    {
        try
        {
            local map = ::MSU.Key.KeyMapSQ;
            local code = _key.getKey().tostring();

            if (code in map && map[code] == "d" && _key.getState() == 1)
            {
                local held = [];

                foreach (k, _ in ::MSU.System.Keybinds.PressedKeys)
                {
                    if (k != "d")
                    {
                        held.push(k);
                    }
                }

                // Only with Ctrl or Shift held: plain WASD camera moves (D with W or A) logged dozens
                // of lines a second (14 Nov).
                if (held.find("ctrl") != null || held.find("shift") != null)
                {
                    held.sort();
                    ::logInfo("Chaos Mind: key D pressed in battle with " + held.reduce(@(a, b) a + "+" + b) + " held.");
                }
            }
        }
        catch (e)
        {
        }

        return __original(_key);
    }
});

// 28 Nov: a battle against a Red Dragon party (the dragon key, an old contract's party) is fought on
// the game's mountain battlefield, as the lair fight is (::ChaosMind.Dragon.BattleTerrain), to the
// dragon's own music (MusicTracks). Dragons only ever come from the world map, so every dragon battle
// starts with it.
::ChaosMind.Dragon.isDragonParty <- function( _party )
{
    try
    {
        if (_party.getFlags().has("ChaosMind.DragonAmbush"))
        {
            return true;
        }

        foreach (t in _party.getTroops())
        {
            if (t.ID == ::Const.EntityType.ChaosMindRedDragon)
            {
                return true;
            }
        }
    }
    catch (e)
    {
    }

    return false;
};

::ChaosMind.HooksMod.hook("scripts/states/world_state", function(q)
{
    if (!q.contains("getLocalCombatProperties", true))
    {
        ::logWarning("Chaos Mind: world_state has no getLocalCombatProperties; dragon battles keep the local terrain.");
        return;
    }

    q.getLocalCombatProperties = @(__original) function( ... )
    {
        local args = [ this ];
        args.extend(vargv);
        local p = __original.acall(args);

        try
        {
            foreach (party in p.Parties)
            {
                if (::ChaosMind.Dragon.isDragonParty(party))
                {
                    p.TerrainTemplate = ::ChaosMind.Dragon.BattleTerrain;
                    p.LocationTemplate = null;
                    p.Music = ::ChaosMind.Dragon.MusicTracks;
                    ::logInfo("Chaos Mind: the Red Dragon is fought on the mountain battlefield, to its own music.");
                    break;
                }
            }
        }
        catch (e)
        {
        }

        return p;
    }
});

// Reachable from any hex next to it (28 Nov, you, with a screenshot of the dragon on a raised plateau
// and "Invalid target!" four times: "it won't let me attack him now"). The game refuses an attack on a
// target more than one height level above or below the attacker (skill.onVerifyTarget:
// MaxLevelDifference 1, readable in Legends' skill.nut). The dragon lands on a flat seven-hex spot,
// which on the mountain battlefield is often a plateau with cliffs around it, so brothers standing
// next to it couldn't hit it (Fatigue Transfer has its own check, which is why it still worked). For a
// target that is a piece of the dragon the height limit is lifted; everything else the game checks
// (an enemy, alive, attackable, line of sight over the hex in between) still applies, and the game's
// hit chance for height still counts. The sword's attacks (Overhead Strike, Split, Swing) and most
// others use this base check; a skill with its own check (Fatigue Transfer) is unaffected.
::ChaosMind.HooksMod.hook("scripts/skills/skill", function(q)
{
    if (!q.contains("onVerifyTarget", true))
    {
        ::logWarning("Chaos Mind: skill.onVerifyTarget not found; the Red Dragon on a plateau can't be reached from below.");
        return;
    }

    q.onVerifyTarget = @(__original) function( _originTile, _targetTile )
    {
        if (__original(_originTile, _targetTile))
        {
            return true;
        }

        try
        {
            if (!this.m.IsTargetingActor || _targetTile.IsEmpty || !_targetTile.IsOccupiedByActor)
            {
                return false;
            }

            local target = _targetTile.getEntity();

            if (target == null || !target.getFlags().has("chaos_mind_red_dragon")
                || ::Math.abs(_targetTile.Level - _originTile.Level) <= this.m.MaxLevelDifference)
            {
                return false;
            }

            local keep = this.m.MaxLevelDifference;
            this.m.MaxLevelDifference = 99;
            local ok = false;

            try
            {
                ok = __original(_originTile, _targetTile);
            }
            catch (e)
            {
            }

            this.m.MaxLevelDifference = keep;
            return ok;
        }
        catch (e)
        {
            return false;
        }
    }
});

// The turn bar shows the dragon's portrait (a plain image) instead of failing to render it
// (ui/mods/chaos_mind/turn_bar.js, 28 Nov).
::Hooks.registerJS("ui/mods/chaos_mind/turn_bar.js");
