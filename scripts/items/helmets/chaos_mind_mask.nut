// The Faceless Mask (1 Dec, you: "make a "mask" that makes me be able to enter the town"): a helmet.
// While the Chaos Mind's wielder wears it, towns that shut their gates on the company let it in, and
// their names on the world map turn from red to purple, and nobles and militia stop attacking it
// (chaos_mind/mask.nut). Looks and protects like
// the game's assassin face mask (Blazing Deserts), which it is built on; no art of its own yet.
this.chaos_mind_mask <- this.inherit("scripts/items/helmets/oriental/assassin_face_mask", {
	m = {},
	function create()
	{
		this.assassin_face_mask.create();
		this.m.ID = ::ChaosMind.Mask.ItemID;
		this.m.Name = "Faceless Mask";
		this.m.Description = "A plain mask of black cloth and lacquer, with nothing to remember it by. Behind it, a man with a cursed blade is just another sellsword at the gate.";
		this.m.Value = ::ChaosMind.Mask.Value;
	}

	function getTooltip()
	{
		local result = this.assassin_face_mask.getTooltip();
		result.push({
			id = 20,
			type = "text",
			icon = "ui/icons/special.png",
			text = "Worn by the Chaos Mind's wielder: towns that shut their gates on your company let you in, nobles and militia don't attack you, and their names on the map turn purple"
		});
		return result;
	}
});
