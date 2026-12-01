// Entering the Duel Of Ages (chaos_mind/ages.nut). Leave your company's mark (record its battle
// formation for other saves), or face a company that left its mark, in this or another save. The
// options are built each time from the records on disk. Victory and Defeat are shown after the battle.
this.chaos_mind_ages_event <- this.inherit("scripts/events/event", {
	m = {
		Recorded = 0,
		Opponent = ""
	},

	function create()
	{
		this.m.ID = "event.location.chaos_mind_ages";
		this.m.Title = "Duel Of Ages";
		this.m.IsSpecial = true;

		this.m.Screens.push({
			ID = "A",
			Text = "[img]gfx/ui/events/event_82.png[/img]"
				+ "Inside the broken walls the wind drops away. Every stone is carved with names, companies long gone and companies that haven't been yet, and some of the cuts are still bright.\n\n"
				+ "An old man sits by the gate with a chisel in his lap. 'Leave your mark,' he says, 'and others will come for you. Or call out one of the names, and they'll answer.'",
			Image = "",
			List = [],
			Characters = [],
			Options = [],

			function start( _event )
			{
				local ages = ::ChaosMind.Ages;
				local records = [];

				try
				{
					records = ages.listRecords();
				}
				catch (e)
				{
					::logWarning("Chaos Mind: Duel Of Ages couldn't list the recorded companies (" + e + ").");
				}

				this.List = [];
				this.Options = [];

				if (records.len() == 0)
				{
					this.List.push({
						id = 10,
						icon = "ui/icons/warning.png",
						text = "No company has left its mark yet. Leave yours here, then come back from another save to face it"
					});
				}
				else
				{
					this.List.push({
						id = 10,
						icon = "ui/icons/special.png",
						text = records.len() + " compan" + (records.len() == 1 ? "y has" : "ies have") + " left a mark" + (records.len() > ages.MaxChoices ? "; the first " + ages.MaxChoices + " by name can be called out" : "")
					});
				}

				local shown = 0;

				foreach (r in records)
				{
					if (shown >= ages.MaxChoices)
					{
						break;
					}

					this.Options.push(_event.makeFightOption(r));
					shown += 1;
				}

				if (records.len() > 0)
				{
					this.Options.push({
						Text = "Strike names from the stones. (Erase records)",

						function getResult( _event )
						{
							return "Erase";
						}
					});
				}

				this.Options.push({
					Text = "Carve our name into the stone. (Leave your mark)",

					function getResult( _event )
					{
						try
						{
							_event.m.Recorded = ::ChaosMind.Ages.record();
						}
						catch (e)
						{
							_event.m.Recorded = 0;
							::logError("Chaos Mind: Duel Of Ages couldn't record the company (" + e + ").");
						}

						return "Marked";
					}
				});
				this.Options.push({
					Text = "Not today.",

					function getResult( _event )
					{
						return 0;
					}
				});
			}
		});

		this.m.Screens.push({
			ID = "Erase",
			Text = "[img]gfx/ui/events/event_82.png[/img]"
				+ "The old man hands you the chisel without a word. Some of the names on these stones are carved twice, some by men who never came back to answer for them.\n\n"
				+ "Whatever you strike out here is gone for good, from every age.",
			Image = "",
			List = [],
			Characters = [],
			Options = [],

			function start( _event )
			{
				local ages = ::ChaosMind.Ages;
				local records = [];

				try
				{
					records = ages.listRecords();
				}
				catch (e)
				{
				}

				this.List = [];
				this.Options = [];
				this.List.push({
					id = 10,
					icon = "ui/icons/warning.png",
					text = records.len() == 0 ? "No names are left on the stones" : "Pick a name to erase it for every save. The tag after # tells same-named companies apart" + (records.len() > ages.MaxErase ? " (the first " + ages.MaxErase + " by name are shown; erase some to see the rest)" : "")
				});

				local shown = 0;

				foreach (r in records)
				{
					if (shown >= ages.MaxErase)
					{
						break;
					}

					this.Options.push(_event.makeEraseOption(r));
					shown += 1;
				}

				this.Options.push({
					Text = "Put the chisel down.",

					function getResult( _event )
					{
						return "A";
					}
				});
			}
		});

		this.m.Screens.push({
			ID = "Marked",
			Text = "[img]gfx/ui/events/event_82.png[/img]"
				+ "The old man cuts your company's name into a fresh stone, and under it the names of the men who stand in its line today. He doesn't ask how to spell them.\n\n"
				+ "'There,' he says. 'Now they'll know where to find you. All of them.'",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Let them come.",

				function getResult( _event )
				{
					return 0;
				}
			}
			],

			function start( _event )
			{
				this.List = [];

				if (_event.m.Recorded > 0)
				{
					this.List.push({
						id = 10,
						icon = "ui/icons/special.png",
						text = "Recorded: " + ::World.Assets.getName() + ", " + _event.m.Recorded + " brothers of the battle line, as they are today. Any save can face them here"
					});
				}
				else
				{
					this.List.push({
						id = 10,
						icon = "ui/icons/warning.png",
						text = "Nothing was recorded (no brothers in the battle line, or the record couldn't be written)"
					});
				}
			}
		});

		this.m.Screens.push({
			ID = "Victory",
			Text = "[img]gfx/ui/events/event_04.png[/img]"
				+ "The last of %opponent% goes down, and for a moment the dead look almost relieved. Then the bodies are gone, and so is their gear, and there is only the wind and the names on the stones.\n\n"
				+ "The old man doesn't look up. 'They'll be back,' he says. 'They always are.'",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Victory over the ages.",

				function getResult( _event )
				{
					return 0;
				}
			}
			],

			function start( _event )
			{
				::ChaosMind.Ages.onBattleOver(true);
			}
		});

		this.m.Screens.push({
			ID = "Defeat",
			Text = "[img]gfx/ui/events/event_82.png[/img]"
				+ "%opponent% holds the ring. Your men drag themselves out through the gate, and behind them the old man is already sweeping the stones.\n\n"
				+ "Their names stay carved where they are. So does the challenge.",
			Image = "",
			List = [],
			Characters = [],
			Options = [
			{
				Text = "Another day.",

				function getResult( _event )
				{
					return 0;
				}
			}
			],

			function start( _event )
			{
				::ChaosMind.Ages.onBattleOver(false);
			}
		});
	}

	// One "face this company" option. Built in a function of its own so each option keeps its own file.
	function makeFightOption( _record )
	{
		local file = _record.File;
		local company = _record.Company;
		local text = "Face " + company + " #" + _record.Tag + " (day " + _record.Day + ", " + _record.Count + " men, average level " + _record.AvgLevel + ")" + (_record.Own ? " [this campaign]" : "");

		return {
			Text = text,
			File = file,
			Company = company,

			function getResult( _event )
			{
				// The option itself carries its file and company (and the closure keeps them too).
				local f = ("File" in this) ? this.File : file;
				local c = ("Company" in this) ? this.Company : company;
				_event.m.Opponent = c;

				try
				{
					::ChaosMind.Ages.startFight(_event, f);
				}
				catch (e)
				{
					::logError("Chaos Mind: Duel Of Ages couldn't start the fight against " + c + " (" + e + ").");
				}

				return 0;
			}
		};
	}

	// One "erase this record" option; back to the Erase screen afterwards, which lists what's left.
	function makeEraseOption( _record )
	{
		local file = _record.File;

		return {
			Text = "Erase " + _record.Company + " #" + _record.Tag + " (day " + _record.Day + ", " + _record.Count + " men, average level " + _record.AvgLevel + ")" + (_record.Own ? " [this campaign]" : ""),
			File = file,

			function getResult( _event )
			{
				local f = ("File" in this) ? this.File : file;

				try
				{
					::ChaosMind.Ages.deleteRecord(f);
				}
				catch (e)
				{
					::logError("Chaos Mind: Duel Of Ages couldn't erase " + f + " (" + e + ").");
				}

				return "Erase";
			}
		};
	}

	function onUpdateScore()
	{
	}

	function onPrepare()
	{
		this.m.Recorded = 0;
	}

	function onPrepareVariables( _vars )
	{
		_vars.push([
			"opponent",
			this.m.Opponent != "" ? this.m.Opponent : "the other company"
		]);
	}

	function onDetermineStartScreen()
	{
		return "A";
	}

	function onClear()
	{
	}
});
