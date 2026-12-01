// The Duel Of Ages (1 Dec, chaos_mind/ages.nut): a legendary location, one per world, always there.
// Entering it fires event.location.chaos_mind_ages: leave your company's mark, or face a company that
// left its mark in another save. The game's fortress ruins figure.
this.chaos_mind_ages_location <- this.inherit("scripts/entity/world/location", {
	m = {},

	function getDescription()
	{
		return "A ring of broken walls older than any kingdom. Names are cut into every stone, thousands of them, and some are still fresh. Here, they say, companies from other ages wait for a fight.";
	}

	function create()
	{
		this.location.create();

		this.m.Name = "Duel Of Ages";
		this.m.TypeID = "location.chaos_mind_ages";
		this.m.LocationType = this.Const.World.LocationType.Unique;

		this.m.IsShowingDefenders = false;
		this.m.IsShowingBanner = false;
		this.m.IsAttackable = false;
		this.m.IsDespawningDefenders = false;

		this.m.VisibilityMult = 0.8;
		this.m.Resources = 0;

		this.m.OnEnter = "event.location.chaos_mind_ages";
	}

	function onSpawned()
	{
		this.m.Name = "Duel Of Ages";
		this.location.onSpawned();
	}

	function onDiscovered()
	{
		this.location.onDiscovered();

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
		local body = this.addSprite("body");
		body.setBrush("world_fortress_ruins");
	}

	function onEnter()
	{
		::World.Events.fire("event.location.chaos_mind_ages");
		return false;
	}

	function onDeserialize( _in )
	{
		this.location.onDeserialize(_in);

		local body = this.getSprite("body");

		if (body != null)
		{
			body.setBrush("world_fortress_ruins");
		}

		this.m.OnEnter = "event.location.chaos_mind_ages";
		this.m.IsAttackable = false;
	}
});
