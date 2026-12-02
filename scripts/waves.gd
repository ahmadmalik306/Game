extends RefCounted
## Campaign data for the prototype chapter.
## Story text is written from the historical record. Where the sources are
## legend or later tradition, the text says so.

const LIST := [
	{
		"title": "The Frontier",
		"year": "c. 1230s",
		"hero": "Ertuğrul",
		"story": "Ertuğrul, leader of a band of Kayı Turkmen, brings his people west to the edge of the Seljuk Sultanate of Rum. Later Ottoman tradition says the Sultan granted them pastures on the Byzantine frontier.\n\nThe new camp is barely pitched before raiders come for the herds.",
		"groups": {"raider": 8},
		"interval": 1.2,
	},
	{
		"title": "The Pastures of Söğüt",
		"year": "c. 1240s-1260s",
		"hero": "Ertuğrul",
		"story": "The tribe settles around Söğüt, near the Sakarya river. Summer pastures in the hills, winter quarters in the valley. The herds grow, and so does the number of people who want them.",
		"groups": {"raider": 10, "soldier": 3},
		"interval": 1.0,
	},
	{
		"title": "The Tekfurs",
		"year": "c. 1270s",
		"hero": "Ertuğrul",
		"story": "The fortified towns nearby are held by Byzantine frontier lords, the tekfurs. Their garrisons, soldiers and archers alike, push back against the newcomers.",
		"groups": {"raider": 6, "soldier": 5, "archer": 5},
		"interval": 0.95,
	},
	{
		"title": "A New Bey",
		"year": "c. 1280",
		"hero": "Osman",
		"story": "Ertuğrul dies in old age. Leadership passes to his son Osman.\n\nUnder Osman, the frontier band begins to turn into something more: a beylik, a small principality of its own. You now ride as Osman.",
		"groups": {"raider": 8, "soldier": 7, "archer": 6},
		"interval": 0.85,
	},
	{
		"title": "Raids and Allies",
		"year": "1290s",
		"hero": "Osman",
		"story": "Osman draws warriors, dervishes and even some local Byzantine notables to his side, and his raids reach further each season. The tekfurs gather a larger force to stop him.",
		"groups": {"raider": 12, "soldier": 10, "archer": 8},
		"interval": 0.7,
	},
	{
		"title": "The Battle of Bapheus",
		"year": "1302",
		"hero": "Osman",
		"story": "Near Nicomedia, at a place the Byzantines called Bapheus, Osman's warriors meet an imperial army sent to end the raids.\n\nVictory here will make his name known across Anatolia.",
		"groups": {"raider": 10, "soldier": 12, "archer": 10, "champion": 1},
		"interval": 0.65,
	},
]

const EPILOGUE := "Osman's victory at Bapheus in 1302 drew warriors from all over Anatolia to his banner.\n\nIn 1326 his son Orhan took the city of Bursa. The small beylik founded on this frontier became the Ottoman state, which lasted for six centuries.\n\nThank you for playing this prototype."
