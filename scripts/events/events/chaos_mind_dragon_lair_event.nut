// Entering the Dragon's Roost (chaos_mind/dragon_lair.nut): attack the Red Dragon or leave.
// Victory and Defeat are shown after the scripted battle (registerToShowAfterCombat).
this.chaos_mind_dragon_lair_event <- this.inherit("scripts/events/event", {
	m = {
		Paid = 0
	},

	function create()
	{
		this.m.ID = "event.location.chaos_mind_dragon_lair";
		this.m.Title = "Dragon's Roost";
		this.m.IsSpecial = true;

		this.m.Screens.push({
			ID = "A",
			Text = "[img]gfx/ui/events/event_143.png[/img]"
				+ "The path ends at a cave mouth wide enough to swallow a keep. The rock around it is glazed black, and the bones of cattle, horses and men lie in drifts down the slope.\n\n"
				+ "Something breathes in the dark. Each breath rolls out of the cave as a wave of heat, and the blade at your side stirs in its scabbard, hungry.\n\n"
				+ "This is where the Red Dragon sleeps.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Wake it. To arms!",

				function getResult( _event )
				{
					::ChaosMind.DragonLair.startFight(_event);
					return 0;
				}
			},
			{
				Text = "Not today. Back down the mountain.",

				function getResult( _event )
				{
					::ChaosMind.DragonLair.unvisit();
					return 0;
				}
			}
			],

			function start( _event )
			{
				this.List.push({
					id = 10,
					icon = "ui/tooltips/warning.png",
					text = "It takes to the sky, and it breathes fire"
				});
				this.List.push({
					id = 11,
					icon = "ui/icons/asset_money.png",
					text = "Its hoard goes to whoever slays it"
				});
			}
		});

		// The dragon is gone (29 Nov): the roost stays, empty until it returns.
		this.m.Screens.push({
			ID = "Empty",
			Text = "[img]gfx/ui/events/event_143.png[/img]"
				+ "The cave mouth is cold. The glazed rock has cracked in the frost, and the bones on the slope lie where the dragon's carcass was dragged apart.\n\n"
				+ "Nothing breathes in the dark. But the scorch marks are too wide for these mountains to stay empty for long.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "We'll be back for the next one.",

				function getResult( _event )
				{
					::ChaosMind.DragonLair.unvisit();
					return 0;
				}
			}
			],

			function start( _event )
			{
				local back = ::ChaosMind.Dragon.getReturnText();
				this.List.push({
					id = 10,
					icon = "ui/icons/warning.png",
					text = back != null ? "The Red Dragon is slain. " + back : "The Red Dragon is slain, and it never returns"
				});
			}
		});

		this.m.Screens.push({
			ID = "Victory",
			Text = "[img]gfx/ui/events/event_140.png[/img]"
				+ "The dragon is dead. It takes the whole company to lever its head off the ground, and the blade drinks so long from the wound that the wielder has to be pulled away.\n\n"
				+ "Deep in the cave lie the bones of everything it has eaten, and the gold it slept on.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Dragonslayers.",

				function getResult( _event )
				{
					return 0;
				}
			}
			],

			function start( _event )
			{
				_event.m.Paid = ::ChaosMind.DragonLair.onVictory();

				if (_event.m.Paid > 0)
				{
					this.List.push({
						id = 10,
						icon = "ui/icons/asset_money.png",
						text = "You gain [color=" + this.Const.UI.Color.PositiveEventValue + "]" + _event.m.Paid + "[/color] Crowns, the bounty on the beast"
					});
				}
				else if (::ChaosMind.Dragon.getRespawns() > 0)
				{
					// A returned dragon (29 Nov): no contract and no bounty, only its hoard.
					this.List.push({
						id = 10,
						icon = "ui/icons/asset_money.png",
						text = "No bounty on a dragon that came back: its hoard is the reward"
					});
				}
				else
				{
					this.List.push({
						id = 10,
						icon = "ui/icons/asset_money.png",
						text = "Return to the town that hired you to be paid"
					});
				}

				local back = ::ChaosMind.Settings.getDragonRespawnDays();

				if (back > 0)
				{
					this.List.push({
						id = 11,
						icon = "ui/icons/warning.png",
						text = "Another dragon will claim this roost in " + back + " days"
					});
				}
			}
		});

		this.m.Screens.push({
			ID = "Defeat",
			Text = "[img]gfx/ui/events/event_143.png[/img]"
				+ "The company flees down the mountain with the roar still in its ears and the smell of burnt men in its clothes. Behind you the dragon settles back into the dark, as if nothing had happened.\n\n"
				+ "The cave isn't going anywhere. Neither is the dragon.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "We'll be back.",

				function getResult( _event )
				{
					return 0;
				}
			}
			],

			function start( _event )
			{
				::ChaosMind.DragonLair.unvisit();
				::logInfo("Chaos Mind: the company lost to the Red Dragon at its lair; the lair stays.");
			}
		});
	}

	function onUpdateScore()
	{
	}

	function onPrepare()
	{
	}

	function onDetermineStartScreen()
	{
		return ::ChaosMind.DragonLair.isDefeated() ? "Empty" : "A";
	}

	function onPrepareVariables( _vars )
	{
	}

	function onClear()
	{
		this.m.Paid = 0;
	}
});
