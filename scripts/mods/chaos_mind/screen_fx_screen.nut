// Squirrel side of the Red Dragon's screen-edge fog and fire (ui/mods/chaos_mind/screen_fx.js).
this.screen_fx_screen <- ::inherit("scripts/mods/msu/ui_screen", {
	m = {},

	function create()
	{
		this.m.ID = "ChaosMindScreenFx";
	}

	function connect()
	{
		this.m.JSHandle = ::UI.connect("ChaosMindScreenFx", this);
	}

	function send( _name, _data )
	{
		if (this.m.JSHandle != null)
		{
			this.m.JSHandle.asyncCall(_name, _data);
		}
	}
});
