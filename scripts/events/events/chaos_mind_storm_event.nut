// Storm the town (chaos_mind/storm.nut): a town whose gates are shut on the company. Storm it or
// leave; a town still Raided from the last time only shows its ashes. Victory and Defeat are shown
// after the scripted battle (registerToShowAfterCombat).
this.chaos_mind_storm_event <- this.inherit("scripts/events/event", {
	m = {
		TownName = "the town"
	},

	function create()
	{
		this.m.ID = "event.chaos_mind_storm";
		this.m.Title = "Shut Gates";
		this.m.IsSpecial = true;

		this.m.Screens.push({
			ID = "A",
			Text = "[img]gfx/ui/events/event_68.png[/img]"
				+ "The gates of %town% are barred before you are within shouting distance. Bells ring along the walls, and the faces above them are pale and angry: word of your company has travelled ahead of it.\n\n"
				+ "No one will trade with you here, no one will hire you, and no one will open those gates. Not willingly.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Then we open them ourselves. Storm the town!",

				function getResult( _event )
				{
					::ChaosMind.Storm.startFight(_event);
					return 0;
				}
			},
			{
				Text = "Not worth the blood. Move on.",

				function getResult( _event )
				{
					::ChaosMind.Storm.Town = null;
					return 0;
				}
			}
			],

			function start( _event )
			{
				local s = ::ChaosMind.Storm;
				local town = s.getTown();

				if (town == null)
				{
					return;
				}

				local who = [];

				foreach (d in s.getDefenders(town))
				{
					who.push(d.What);
				}

				this.List.push({
					id = 10,
					icon = "ui/icons/warning.png",
					text = "Defended by " + (who.len() > 0 ? who.reduce(@(a, b) a + " and " + b) : "its militia") + (s.isSouthernTown(town) || s.isMilitaryTown(town) ? ", behind stone walls" : ", behind a palisade")
				});
				this.List.push({
					id = 11,
					icon = "ui/icons/relations.png",
					text = "Attacking costs [color=" + this.Const.UI.Color.NegativeEventValue + "]" + s.StormTownLoss + "[/color] relation with the town and [color=" + this.Const.UI.Color.NegativeEventValue + "]" + s.StormHouseLoss + "[/color] with its lords, win or lose"
				});
				this.List.push({
					id = 12,
					icon = "ui/icons/asset_money.png",
					text = "Win, and its coin and some of its market goods are yours; the town is Raided for " + s.RaidedDays + " days"
				});
			}
		});

		this.m.Screens.push({
			ID = "Ashes",
			Text = "[img]gfx/ui/events/event_94.png[/img]"
				+ "Smoke still hangs over %town%. The gate you broke is propped up with carts, and the few people left on the walls duck out of sight when they see your banner.\n\n"
				+ "There is nothing left in there worth the trouble. Not yet.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Leave them to their ashes.",

				function getResult( _event )
				{
					::ChaosMind.Storm.Town = null;
					return 0;
				}
			}
			],

			function start( _event )
			{
				this.List.push({
					id = 10,
					icon = "ui/icons/warning.png",
					text = "It can be stormed again once it's no longer Raided"
				});
			}
		});

		this.m.Screens.push({
			ID = "Victory",
			Text = "[img]gfx/ui/events/event_04.png[/img]"
				+ "%town% has fallen. The last defenders throw down their spears in the square, and your men go from house to house with sacks.\n\n"
				+ "By nightfall the company is heavier by a good deal of coin, and %town% is lighter by a good deal more.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Load the wagons.",

				function getResult( _event )
				{
					return 0;
				}
			}
			],

			function start( _event )
			{
				local loot = ::ChaosMind.Storm.onVictory();

				if (loot.Crowns > 0)
				{
					this.List.push({
						id = 10,
						icon = "ui/icons/asset_money.png",
						text = "You gain [color=" + this.Const.UI.Color.PositiveEventValue + "]" + loot.Crowns + "[/color] Crowns"
					});
				}

				foreach (i, name in loot.Items)
				{
					this.List.push({
						id = 11 + i,
						icon = "ui/icons/special.png",
						text = "You gain " + name
					});
				}

				this.List.push({
					id = 20,
					icon = "ui/icons/warning.png",
					text = _event.m.TownName + " is Raided for " + ::ChaosMind.Storm.RaidedDays + " days"
				});
			}
		});

		this.m.Screens.push({
			ID = "Defeat",
			Text = "[img]gfx/ui/events/event_68.png[/img]"
				+ "The assault breaks on the walls of %town%. Your men fall back under a hail of stones and jeers, dragging the wounded with them.\n\n"
				+ "The gates stay shut. The town will remember this, and so will its lords.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Fall back.",

				function getResult( _event )
				{
					return 0;
				}
			}
			],

			function start( _event )
			{
				::ChaosMind.Storm.onDefeat();
			}
		});
	}

	function onUpdateScore()
	{
	}

	function onPrepare()
	{
		local town = ::ChaosMind.Storm.getTown();
		this.m.TownName = town != null ? town.getName() : "the town";
	}

	function onDetermineStartScreen()
	{
		local town = ::ChaosMind.Storm.getTown();
		return town != null && ::ChaosMind.Storm.isRaided(town) ? "Ashes" : "A";
	}

	function onPrepareVariables( _vars )
	{
		_vars.push([
			"town",
			this.m.TownName
		]);
	}

	function onClear()
	{
	}
});
