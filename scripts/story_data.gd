extends RefCounted

const NAMES = ["Ash Entrance","Iron Causeway","Ember Vault","Crucible Maze","Reactor Core"]
const BOSSES = ["The Gatekeeper","Iron Colossus","Hollow Warden","Ash, the Rival","The Overseer"]
const CAST = ["Runner","Vela","Iven","Ash","Overseer","Gatekeeper","Mara"]
const CHAPTERS = [
	{"secret":Vector2(58,355),"stages":[
		{"type":"talk","scene":"AWAKENING","lines":[["IVEN","The outer ring has gone dark. Can you hear me?"],["RUNNER","Where am I? My hands... I remember the heat."],["IVEN","Ash Entrance. Follow the old lamps. Keep that iron blade close."],["RUNNER","Then I will find a way through."]]},
		{"type":"visit","label":"Inspect the lamp relay","pos":Vector2(75,65),"journal":0,"lines":[["RUNNER","The relay was cut from inside."],["IVEN","Someone wanted the entrance sealed. The gate still has power."]]},
		{"type":"fight","label":"Clear the entrance","kinds":[0,0,0,1],"pos":Vector2(260,210)},
		{"type":"visit","label":"Rescue the trapped worker","pos":Vector2(610,345),"lines":[["MARA","I thought the lamps were going out for good."],["RUNNER","The passage is clear. Follow the light back to the forge."],["MARA","Tell Vela I still have her tools."]]},
		{"type":"talk","scene":"THE GATE","lines":[["GATEKEEPER","No passage. The command is absolute."],["RUNNER","There are people on the other side."],["IVEN","The old flail is still on the rack. Take it before the gate opens."],["RUNNER","The chain feels right in my hands."],["IVEN","Move in circles to build speed. Press Q to switch weapons."],["GATEKEEPER","There were always people."]]},
		{"type":"boss","label":"Defeat the Gatekeeper"},
		{"type":"talk","scene":"AFTER THE GATE","lines":[["IVEN","The gate is open. Someone sent that command from the core."],["RUNNER","I will ask them why."],["VELA","If you make it to the Causeway, find my forge."]]}
	]},
	{"secret":Vector2(650,65),"stages":[
		{"type":"talk","scene":"IRON CAUSEWAY","lines":[["VELA","The Gatekeeper fell. I see you found the old flail."],["RUNNER","I need a route to the core."],["VELA","First, restore the bridge relays. The old machinery still listens to them."]]},
		{"type":"visit","label":"Restore the bridge relay","pos":Vector2(65,75),"journal":1,"lines":[["VELA","That signature belongs to the Overseer."],["IVEN","The bridge was ordered shut before the first tremor."]]},
		{"type":"fight","label":"Secure the crossing","kinds":[0,1,0,2,1],"pos":Vector2(470,210)},
		{"type":"visit","label":"Reconnect the bridge circuit","pos":Vector2(650,345),"lines":[["MARA","I reached the forge. The workers are ready to help."],["VELA","The circuit is live. The Colossus is waking."]]},
		{"type":"talk","scene":"THE COLOSSUS","lines":[["VELA","The Colossus guards the second relay. Its plating opens between pulses."],["RUNNER","I will wait for an opening."]]},
		{"type":"boss","label":"Break the Colossus guard"},
		{"type":"talk","scene":"A NEW STEP","lines":[["VELA","The relay is yours. I tuned your stride with its charge."],["RUNNER","I can move through the pulse now."],["IVEN","The vault is open. Something inside is calling your name."]]}
	]},
	{"secret":Vector2(55,350),"stages":[
		{"type":"talk","scene":"EMBER VAULT","lines":[["IVEN","Cinderrot is spreading through the archives."],["RUNNER","Is it alive?"],["IVEN","It remembers every worker the furnace consumed. That is close enough."]]},
		{"type":"visit","label":"Recover the vault record","pos":Vector2(75,70),"journal":2,"lines":[["RUNNER","A record of the first runner. The chain held the core in balance."],["VELA","The flail's old cradle is nearby. Go to it."]]},
		{"type":"visit","label":"Inspect the empty flail cradle","pos":Vector2(650,345),"lines":[["VELA","This cradle once held the flail you found at the gate."],["IVEN","The chain carried a charge between the runner and the core."],["RUNNER","Then the core will know we are coming."]]},
		{"type":"visit","label":"Read the first runner's testimony","pos":Vector2(65,340),"lines":[["IVEN","The first runner did not vanish. Their memories were fed into the core."],["RUNNER","Then the voices are the people it took."]]},
		{"type":"fight","label":"Test the tether in the vault","kinds":[4,5,0,6,5],"pos":Vector2(350,210)},
		{"type":"talk","scene":"HOLLOW RECORD","lines":[["IVEN","The Warden is a memory caught in the furnace."],["RUNNER","Then I will find the real one."]]},
		{"type":"boss","label":"Defeat the Hollow Warden"},
		{"type":"talk","scene":"THE RECORD","lines":[["IVEN","The Overseer built Cinderrot as a way to keep the furnace alive."],["RUNNER","It is using the whole city as fuel."]]}
	]},
	{"secret":Vector2(55,350),"stages":[
		{"type":"talk","scene":"CRUCIBLE MAZE","lines":[["ASH","You have my tether. I wondered when it would wake up."],["RUNNER","Who are you?"],["ASH","The one who tried to stop the core last time. Follow me if you want the truth."]]},
		{"type":"visit","label":"Follow Ash's signal","pos":Vector2(650,65),"journal":3,"lines":[["ASH","The maze keeps a copy of every choice you make."],["RUNNER","Then it knows I am coming."],["ASH","Good. Let it be afraid."]]},
		{"type":"fight","label":"Open the inner passage","kinds":[5,6,7,4,1,5],"pos":Vector2(360,210)},
		{"type":"visit","label":"Disable the maze relay","pos":Vector2(70,70),"lines":[["ASH","The press cycles when the core pulls on the chain. I could never get past it."],["RUNNER","The relay is down. We can take the quiet path together."]]},
		{"type":"talk","scene":"THE RIVAL","lines":[["ASH","I cannot let you into the core untested."],["RUNNER","We do not have to fight."],["ASH","Show me you can keep up."]]},
		{"type":"boss","label":"Survive Ash's challenge"},
		{"type":"talk","scene":"AN ALLIANCE","lines":[["ASH","Enough. The Overseer cannot control the tether when it is yours."],["RUNNER","Come with me."],["ASH","I will hold the passage. Go finish this."]]}
	]},
	{"secret":Vector2(650,65),"stages":[
		{"type":"talk","scene":"REACTOR CORE","lines":[["VELA","The furnace is failing. You have minutes, perhaps less."],["IVEN","There are three ways to end the cycle. I have opened the controls for you."],["RUNNER","I will decide when I see the core."]]},
		{"type":"visit","label":"Open the core controls","pos":Vector2(65,75),"journal":4,"lines":[["OVERSEER","I kept this city warm for centuries."],["RUNNER","You kept it afraid."],["OVERSEER","Then come and see what warmth costs."]]},
		{"type":"visit","label":"Release the worker lifts","pos":Vector2(650,345),"lines":[["MARA","The lifts are moving. Everyone can reach the surface if they need to."],["VELA","Whatever you decide at the core, they have a way out."]]},
		{"type":"fight","label":"Reach the central chamber","kinds":[6,7,4,2,5,6,1],"pos":Vector2(350,210)},
		{"type":"talk","scene":"THE OVERSEER","lines":[["OVERSEER","I am the last hand on the furnace."],["RUNNER","The people can tend it themselves."],["OVERSEER","Prove that you can carry its weight."]]},
		{"type":"boss","label":"Confront the Overseer"},
		{"type":"choice","label":"Choose the furnace's fate"},
		{"type":"talk","scene":"EPILOGUE","lines":[["IVEN","The old command is gone. The city can finally choose."],["VELA","Whatever comes next, we build it together."],["RUNNER","Then let us go home."]]}
	]}
]
const JOURNAL = [
	["Gate order","The entrance was sealed before the tremor. The order bears the core's seal."],
	["Relay ledger","The bridge relay recorded the Overseer's signature hours before the collapse."],
	["First runner","The tether once balanced the core. Its first keeper vanished into the vault."],
	["Maze echo","The maze stores the choices of those who cross it. Ash learned to read the echoes."],
	["Core protocol","The core has three paths: restore its balance, extinguish it, or reclaim control."],
	["Lampkeeper's note","We left the lamps lit for anyone still trying to find the entrance."],
	["Bridge letter","A mechanic hid a letter for her brother beneath the third bridge plate."],
	["Vault testimony","Cinderrot carries voices. The furnace has been taking more than heat."],
	["Ash's log","I came back alone. I will not let the next runner enter the core unprepared."],
	["Last shift","The workers planned to tend the furnace together. The Overseer denied their request."]
]
const ENDINGS = [
	["RESTORE","The tether settles into the cradle. The furnace learns a gentler rhythm, and the city shares its heat."],
	["EXTINGUISH","The core falls quiet. The city leaves the foundry behind and sees the sky together."],
	["RECLAIM","You take the controls. The furnace obeys, but its voices remain. A new keeper must choose what comes next."]
]
const WEAPONS = ["Iron blade","Forge maul","Twin batons"]
const COSTS = [0,180,320]
const DIFFICULTIES = ["Story","Standard","Reforged"]
