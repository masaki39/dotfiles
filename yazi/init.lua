require("starship"):setup()
require("git"):setup()
require("full-border"):setup()
require("session"):setup({
	sync_yanked = true,
})

-- Always show the tab bar, even with a single tab
function Tabs.height() return 1 end
