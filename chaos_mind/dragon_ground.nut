// The Red Dragon's battle ground (27 Nov, you: "can you please make the terrain use the lava_tile and
// rock tile for the dragon"): whenever a Red Dragon enters a battle (its lair, the dragon key on the
// world map or in a battle, the contract's party), the battlefield's ground is redrawn as scorched black
// rock with a few pools of lava. The tiles are cut from Used_photos/lava_tile_dragon.jpg and
// normal_rock_dragon.webp (tools/make_dragon_tiles.py, brushes/chaos_mind_tiles.brush).
// Same day (you: "they burn, but make a random number so that there are not many tiles of lava. also,
// when you hover over it, it tells you it gives damage"): only LavaMin-LavaMax lava tiles per battle,
// in one to three small pools, and each carries a lasting tile effect like the game's fire: the game's
// own fire damage (onApplyFire: 15-30, burning injuries, fire immunity respected) to anyone who steps
// onto it or ends a turn on it, and a red line when you hover over it. The dragon itself doesn't burn.
// Rock tiles only change the look: every tile keeps its terrain type, height and objects. Water stays.
// Second version (27 Nov): the first battle with this crashed in tactical_state.onRender. The game
// draws its ground from the one terrain texture, and the first version swapped tiles' own brushes for
// ones on our sheet. Now the rock and lava are laid on top of the ground as decals (spawnDetail, like
// the scorch mark a fire bomb leaves), and the tiles themselves are left untouched.
::ChaosMind.DragonGround <- {
    // The burning lava tiles look like the dragon's own ground since 28 Nov (you: "the background doesn't
    // match the tiles of the dragon. can we add more lava/volcano tiles at random"): bright hexes cut from
    // the same picture as its lava plate (tools/make_volcanic_tiles.py, brushes/chaos_mind_volcanic.brush).
    // Before, the molten splashes of row 54, tile_chaos_mind_lava_01-04 (still on chaos_mind_tiles.brush).
    Lava = [ "tile_chaos_mind_volcanic_hot_01", "tile_chaos_mind_volcanic_hot_02", "tile_chaos_mind_volcanic_hot_03", "tile_chaos_mind_volcanic_hot_04" ],
    // And scattered volcanic rock, the same ground cooled down (dark, embers in the cracks): only looks,
    // no damage and no tooltip. VolcanicPatches small patches of VolcanicSize hexes each, anywhere but
    // water and the lava.
    Volcanic = [ "tile_chaos_mind_volcanic_01", "tile_chaos_mind_volcanic_02", "tile_chaos_mind_volcanic_03",
                 "tile_chaos_mind_volcanic_04", "tile_chaos_mind_volcanic_05", "tile_chaos_mind_volcanic_06" ],
    VolcanicPatches = [ 12, 18 ],
    VolcanicSize = [ 2, 6 ],
    // Every other tile gets a see-through black hex (28 Nov, you, with a screenshot of the brown stone:
    // "can we darken the background?"). The game's battle lighting (night, time of day) is set by the
    // engine and not reachable from scripts, so the stone is shaded instead: 45% black on each tile's
    // top (tools/make_volcanic_tiles.py SHADE). Cliff sides keep their colour, so the levels still read.
    // null switches it off.
    Shade = "tile_chaos_mind_volcanic_shade",
    Rock = [ "tile_chaos_mind_rock_01", "tile_chaos_mind_rock_02", "tile_chaos_mind_rock_03", "tile_chaos_mind_rock_04" ],
    LavaMin = 4,
    LavaMax = 10,
    Pools = [ 1, 3 ],
    EffectType = "chaos_mind_lava",
    Tooltip = "Lava: anyone who steps onto it or ends their turn on it takes 15-30 fire damage",

    function isWater( _tile )
    {
        local t = ::Const.Tactical.TerrainType;
        return ("ShallowWater" in t && _tile.Type == t.ShallowWater) || ("DeepWater" in t && _tile.Type == t.DeepWater);
    }

    function isDragon( _entity )
    {
        return _entity != null && _entity.getFlags().has("chaos_mind_red_dragon");
    }

    function isLava( _tile )
    {
        return _tile.Properties.Effect != null && ("Type" in _tile.Properties.Effect) && _tile.Properties.Effect.Type == this.EffectType;
    }

    // The tile effect's damage: the game's own fire, except on the dragon and its pieces.
    function onLava( _tile, _entity )
    {
        if (::ChaosMind.DragonGround.isDragon(_entity))
        {
            return;
        }

        ::Const.Tactical.Common.onApplyFire(_tile, _entity);
    }

    function makeEffect()
    {
        return {
            Type = this.EffectType,
            Tooltip = this.Tooltip,
            IsPositive = false,
            IsAppliedAtRoundStart = false,
            IsAppliedAtTurnEnd = true,
            IsAppliedOnMovement = false,
            IsAppliedOnEnter = true,
            IsByPlayer = false,
            // Lasts the whole battle.
            Timeout = ::Time.getRound() + 9999,
            Callback = ::ChaosMind.DragonGround.onLava,
            // The AI steers around it, except the dragon, which can't be hurt by it.
            function Applicable( _a )
            {
                return !::ChaosMind.DragonGround.isDragon(_a);
            }
        };
    }

    function canBeLava( _tile )
    {
        return !this.isWater(_tile) && _tile.IsEmpty && _tile.Properties.Effect == null;
    }

    // LavaMin-LavaMax tiles, in a few small pools grown hex by hex from random seeds.
    function pickLava( _size )
    {
        local wanted = ::Math.rand(this.LavaMin, this.LavaMax);
        local pools = ::Math.rand(this.Pools[0], this.Pools[1]);
        local chosen = {};
        local count = 0;

        for (local p = 0; p < pools && count < wanted; ++p)
        {
            local quota = p == pools - 1 ? wanted - count : ::Math.max(1, wanted / pools);
            local seed = null;

            for (local tries = 0; tries < 200 && seed == null; ++tries)
            {
                // away from the map's edge, where the companies deploy
                local t = ::Tactical.getTileSquare(::Math.rand(3, _size.X - 4), ::Math.rand(3, _size.Y - 4));

                if (this.canBeLava(t) && !(t.ID in chosen))
                {
                    seed = t;
                }
            }

            if (seed == null)
            {
                continue;
            }

            local pool = [ seed ];
            chosen[seed.ID] <- seed;
            ++count;

            for (local tries = 0; tries < 60 && pool.len() < quota; ++tries)
            {
                local from = pool[::Math.rand(0, pool.len() - 1)];
                local d = ::Math.rand(0, 5);

                if (!from.hasNextTile(d))
                {
                    continue;
                }

                local t = from.getNextTile(d);

                if (this.canBeLava(t) && !(t.ID in chosen))
                {
                    pool.push(t);
                    chosen[t.ID] <- t;
                    ++count;
                }
            }
        }

        return chosen;
    }

    // Patches of cooled volcanic rock (28 Nov): random seeds, each grown hex by hex to VolcanicSize.
    function pickVolcanic( _size, _lava )
    {
        local chosen = {};
        local patches = ::Math.rand(this.VolcanicPatches[0], this.VolcanicPatches[1]);

        for (local p = 0; p < patches; ++p)
        {
            local seed = null;

            for (local tries = 0; tries < 100 && seed == null; ++tries)
            {
                local t = ::Tactical.getTileSquare(::Math.rand(0, _size.X - 1), ::Math.rand(0, _size.Y - 1));

                if (!this.isWater(t) && !(t.ID in _lava) && !(t.ID in chosen))
                {
                    seed = t;
                }
            }

            if (seed == null)
            {
                continue;
            }

            local patch = [ seed ];
            chosen[seed.ID] <- seed;
            local want = ::Math.rand(this.VolcanicSize[0], this.VolcanicSize[1]);

            for (local tries = 0; tries < 40 && patch.len() < want; ++tries)
            {
                local from = patch[::Math.rand(0, patch.len() - 1)];
                local d = ::Math.rand(0, 5);

                if (!from.hasNextTile(d))
                {
                    continue;
                }

                local t = from.getNextTile(d);

                if (!this.isWater(t) && !(t.ID in _lava) && !(t.ID in chosen))
                {
                    patch.push(t);
                    chosen[t.ID] <- t;
                }
            }
        }

        return chosen;
    }

    // Bare ground first (28 Nov, you: "I need the trees and the grass between the tiles to disappear"):
    // trees, bushes and boulders go wherever no one stands; at a battle's start the plants and other
    // ground clutter go too (later, e.g. the dragon key mid-fight, corpses and loot are kept).
    function clearTile( _tile, _atStart )
    {
        if (!_tile.IsEmpty && !_tile.IsOccupiedByActor)
        {
            _tile.removeObject();
        }

        if (_atStart && !this.ClearFailed)
        {
            try
            {
                _tile.clear();
            }
            catch (e)
            {
                this.ClearFailed = true;
                ::logWarning("Chaos Mind: the dragon's battlefield keeps its plants (tile.clear: " + e + ").");
            }
        }
    }

    ClearFailed = false,

    // A ground decal from _set on _tile (the call a fire bomb uses for its scorch mark).
    function layOn( _tile, _set )
    {
        _tile.spawnDetail(_set[::Math.rand(0, _set.len() - 1)], ::Const.Tactical.DetailFlag.Scorchmark, ::Math.rand(0, 1) == 1, true);
    }

    function apply()
    {
        if (!::Tactical.isActive())
        {
            return;
        }

        // One redraw per battle (the dragon key can drop a second dragon into the same fight). The game
        // makes a new battle state for every battle, so the mark goes there.
        local state = ::Tactical.State;

        if (state == null || ("ChaosMindGroundDone" in state.m))
        {
            return;
        }

        state.m.ChaosMindGroundDone <- true;
        // Watch for brothers standing in its fire, for the burning screen margins (28 Nov).
        ::ChaosMind.ScreenFx.watch();
        local size = ::Tactical.getMapSize();
        local atStart = ::Time.getRound() <= 1;
        local cleared = 0;

        // Clear the field before choosing lava, so the pools can go where trees stood.
        for (local x = 0; x < size.X; ++x)
        {
            for (local y = 0; y < size.Y; ++y)
            {
                try
                {
                    this.clearTile(::Tactical.getTileSquare(x, y), atStart);
                    ++cleared;
                }
                catch (e)
                {
                }
            }
        }

        // No rock decals any more (28 Nov, you: "this looks bad. why is the grass still present. can you add
        // some kind of levels to this?"): laid over every tile they hid the height levels and the game
        // still drew its grass edges on top. Dragon battles now use the game's own mountain battlefield
        // (Dragon.BattleTerrain: stone tiles, real levels), and only the lava pools are laid on it.
        local lava = this.pickLava(size);
        local volcanic = this.pickVolcanic(size, lava);

        // The rest of the ground darkened first (28 Nov, Shade), so the lava and rock laid after it
        // stay bright on top.
        local shaded = 0;

        for (local x = 0; x < size.X && this.Shade != null; ++x)
        {
            for (local y = 0; y < size.Y; ++y)
            {
                try
                {
                    local tile = ::Tactical.getTileSquare(x, y);

                    if (!this.isWater(tile) && !(tile.ID in lava) && !(tile.ID in volcanic))
                    {
                        tile.spawnDetail(this.Shade, ::Const.Tactical.DetailFlag.Scorchmark, false, true);
                        ++shaded;
                    }
                }
                catch (e)
                {
                    ::logWarning("Chaos Mind: the dragon's battlefield couldn't be darkened (" + e + ").");
                    x = size.X;
                    break;
                }
            }
        }

        local pools = 0;

        foreach (id, tile in lava)
        {
            try
            {
                this.layOn(tile, this.Lava);
                tile.Properties.Effect = this.makeEffect();
                ::Tactical.Entities.addTileEffect(tile, tile.Properties.Effect, []);
                ++pools;
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: a lava tile couldn't be made (" + e + ").");
            }
        }

        local rock = 0;

        foreach (id, tile in volcanic)
        {
            try
            {
                this.layOn(tile, this.Volcanic);
                ++rock;
            }
            catch (e)
            {
                ::logWarning("Chaos Mind: a volcanic rock tile couldn't be laid (" + e + ").");
                break;
            }
        }

        ::logInfo("Chaos Mind: the Red Dragon's battlefield is scorched (" + cleared + " tiles cleared" + (atStart ? "" : ", trees only") + ", " + pools + " lava tiles that burn, " + rock + " of cooled volcanic rock, " + shaded + " darkened).");
    }
};
