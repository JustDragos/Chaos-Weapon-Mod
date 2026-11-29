// The Red Dragon's lair (27 Nov, chaos_mind/dragon_lair.nut): a legendary location among the
// mountains, in the world from the campaign's start (always: its on/off setting is gone since 28 Nov).
// Entering it fires event.location.chaos_mind_dragon_lair (attack or leave); the battle is
// scripted from there, as the game's Icy Cave does. Gone once the dragon is slain; a new one appears
// when it returns (Mod Settings -> Mod specific -> Dragon respawn, 29 Nov).
this.chaos_mind_dragon_lair_location <- this.inherit("scripts/entity/world/location", {
	m = {},

	function getDescription()
	{
		return "Scorched rock and split bones ring a cave mouth high among the crags. The air above it shimmers with heat, and nothing grows for a mile around.";
	}

	function create()
	{
		this.location.create();

		this.m.Name = "Dragon's Roost";
		this.m.TypeID = "location.chaos_mind_dragon_lair";
		this.m.LocationType = this.Const.World.LocationType.Unique;

		this.m.IsShowingDefenders = false;
		this.m.IsShowingBanner = false;
		this.m.IsAttackable = false;
		this.m.IsDespawningDefenders = false;

		this.m.VisibilityMult = 0.8;
		this.m.Resources = 0;

		this.m.OnEnter = "event.location.chaos_mind_dragon_lair";
	}

	function onSpawned()
	{
		this.m.Name = "Dragon's Roost";
		this.location.onSpawned();
	}

	function onDiscovered()
	{
		this.location.onDiscovered();

		// Counts towards the game's "legendary locations discovered", as its own legendary sites do.
		try
		{
			this.World.Flags.increment("LegendaryLocationsDiscovered", 1);
		}
		catch (e)
		{
		}
	}

	function onInit()
	{
		this.location.onInit();

		// The game's own cave figure (vanilla brush).
		local body = this.addSprite("body");
		body.setBrush("world_cave_01");
	}

	function onEnter()
	{
		::World.Events.fire("event.location.chaos_mind_dragon_lair");
		return false;
	}

	function onDeserialize( _in )
	{
		this.location.onDeserialize(_in);

		local body = this.getSprite("body");

		if (body != null)
		{
			body.setBrush("world_cave_01");
		}

		this.m.OnEnter = "event.location.chaos_mind_dragon_lair";
		this.m.IsAttackable = false;
	}
});
