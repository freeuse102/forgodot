extends Node

## All Hindi/Hinglish story dialogues, item names, notes, cutscene lines, and 3 ending scripts.

const ITEM_NAMES := {
	"crowbar": "Crowbar (Sariya)",
	"bolt_cutters": "Bolt Cutters",
	"padlock_key": "Padlock Key",
	"backyard_key": "Backyard Key",
	"shed_key": "Shed Key",
	"cellar_key": "Basement Cellar Key",
	"safe_key": "Safe Key (Chabhi)",
	"fuse": "Main Fuse",
	"car_battery": "Car Battery",
	"fuel_can": "Petrol Can",
	"wrench": "Wrench (Pana)",
	"car_key": "Car Key",
	"stun_gun": "Pavitra Stun Gun",
	"old_locket": "Rohan Ka Locket",
	"ritual_lamp": "Purana Diya",
	"rohan_cell_key": "Tunnel Cell Key",
	"battery": "Torch Battery",
	"stun_dart": "Stun Dart",
	"decoy_bottle": "Khaali Bottle",
}

const ITEM_HINTS := {
	"crowbar": "Main Door ke planks todne ya Dadi ko stun karne ke kaam aayega.",
	"bolt_cutters": "Main Door ki moti chain kaatne ke kaam aayega.",
	"padlock_key": "Main Door ka bada tala kholti hai.",
	"backyard_key": "Ground floor ke pichhle darwaze se Backyard jaane ke liye.",
	"shed_key": "Backyard ke Tool Shed ka tala kholti hai.",
	"cellar_key": "Basement ke gupt Ritual Room ka darwaza kholti hai.",
	"safe_key": "Master Bedroom ki almari/safe kholne ke liye.",
	"fuse": "Basement ke fuse box mein lagao — Main Door Keypad chalu hoga.",
	"car_battery": "Backyard wali purani car mein lagao.",
	"fuel_can": "Backyard wali purani car mein petrol bharo.",
	"wrench": "Backyard car ka engine tight karo.",
	"car_key": "Purani car start karke gate todne ke liye!",
	"stun_gun": "Door se Dadi ko 35 second ke liye behosh karegi!",
	"old_locket": "Basement Ritual Altar par rakho (Ending 3).",
	"ritual_lamp": "Basement Ritual Altar par rakho (Ending 3).",
	"rohan_cell_key": "Basement mein Rohan ka pinjra kholne ke liye (True Ending).",
}


func get_item_name(item_id: String) -> String:
	return ITEM_NAMES.get(item_id, item_id.capitalize())


func get_item_hint(item_id: String) -> String:
	return ITEM_HINTS.get(item_id, "Dhyan se rakho.")


func get_notes() -> Dictionary:
	return {
		"note_1": {
			"title": "Diary Panna #1 — Guest Room",
			"body": "Main Aarav... mera chhota bhai Rohan pichhle hafte is Purani Haveli ke paas gayab hua tha.\n\nYahan ki Dadi aam insaan nahi hai. Uske kaan bahut tez hain — daudoge ya kuch giraoge toh woh turant aa jayegi!\n\nChhupne ke liye: Bed ke neeche ya Almari ke andar jao.",
		},
		"note_2": {
			"title": "Rohan Ka Khat — Study Room",
			"body": "Bhaiya agar tum yeh padh rahe ho toh Main Door par 4 taale lage hain:\n1) Lakdi ke planks (Crowbar)\n2) Lohe ki chain (Bolt Cutters)\n3) Bada padlock (Padlock Key)\n4) Electronic Keypad — iska CODE hai: " + GameState.keypad_code + "\n\nFuse Basement ke boiler room ke paas rakha hai!",
		},
		"note_3": {
			"title": "Purana Akhbar — Kitchen",
			"body": "1984 ki khabar: Is haveli ki malikin 'Dadi Kamla' ne apne kho gaye bete ki aatma ko wapas bulane ke liye Basement mein ek gupt tunnel banwaya tha.\n\nHar 10 saal mein woh ek naye ladke ko pakad kar neeche band kar deti hai.\n\n(Master Safe Code: 1984)",
		},
		"note_4": {
			"title": "Mechanic Ki Parchi — Backyard Shed",
			"body": "Pichhle gate se bhaagna ho toh purani car abhi bhi start ho sakti hai!\nBas chahiye:\n- Car Battery\n- Petrol Can\n- Wrench (Pana)\n- Car Key\n\nGate ke bahar seedha shehar ki sadak jaati hai.",
		},
		"note_5": {
			"title": "Aakhiri Sach — Master Bedroom",
			"body": "Dadi ka shraap todne ka sirf ek hi rasta hai — Rohan ka Locket aur Purana Diya Basement ke gupt Ritual Altar par rakho!\n\nUsse Dadi kamzor pad jayegi aur tum Rohan ko ZINDA bahar nikaal sakte ho!\n\n(Basement Altar mein Cellar Key zaroor chahiye.)",
		},
	}


func get_intro_cutscene() -> Array[Dictionary]:
	return [
		{
			"speaker": "Aarav",
			"text": "Raat ke 2 baj chuke hain... gaadi ka engine bhi is sunsaan jungle mein band ho gaya.",
			"duration": 3.6,
		},
		{
			"speaker": "Aarav",
			"text": "Rohan ka aakhiri phone location yahin tha... is Purani Haveli ke bahar.",
			"duration": 3.6,
		},
		{
			"speaker": "Aarav",
			"text": "Rohan?! Koi hai andar? Darwaza apne aap kaise khul gaya...",
			"duration": 3.8,
		},
		{
			"speaker": "???",
			"text": "DHADAAM! (Main door peeche se band ho jata hai...)",
			"duration": 2.8,
		},
		{
			"speaker": "Dadi",
			"text": "Aa gaya mere bachhe... tera bhai bhi neeche intezaar kar raha hai. Is ghar se koi zinda nahi jaata.",
			"duration": 4.8,
		},
		{
			"speaker": "Aarav",
			"text": "Aah! Sar ghoom raha hai... Raat 1 shuru hui. Mujhe yahan se nikalna hoga!",
			"duration": 3.8,
		},
	]


func get_night_wakeup_lines(night: int) -> Dictionary:
	match night:
		2:
			return {"speaker": "Aarav", "text": "Raat 2... Sar phat raha hai. Dadi ne mujhe wapas is kamre mein phenk diya!"}
		3:
			return {"speaker": "Aarav", "text": "Raat 3... Chot gehri hai. Is baar crouch karke chalo aur shor mat karna!"}
		4:
			return {"speaker": "Aarav", "text": "Raat 4... Yeh shaayad aakhiri mauka hai. Bed ya Almari mein chhupna."}
		5:
			return {"speaker": "Aarav", "text": "AAKHIRI RAAT (5/5)! Aaj agar Dadi ne pakda toh sab khatam..."}
		_:
			return {"speaker": "Aarav", "text": "Raat 1... Mujhe is Guest Room se nikal kar apne bhai Rohan ko dhoondhna hai!"}


func get_faint_card_line(night: int) -> String:
	match night:
		2:
			return "Dadi ke hamle se tum behosh ho gaye... Aankh khuli toh wahi purana Guest Room."
		3:
			return "Behoshi ke baad phir wahi kamra... Dadi neeche ghoom rahi hai!"
		4:
			return "Jism kaamp raha hai... Sirf 2 raatein bachi hain!"
		5:
			return "Yeh tumhari AAKHIRI RAAT hai. Bahut sambhal kar nikalna..."
		_:
			return "Raat ka kohra gehra hai..."


func get_ending_cutscene(ending_id: String) -> Array[Dictionary]:
	match ending_id:
		"main_door":
			return [
				{"speaker": "Aarav", "text": "Haan! Main Door khul gaya... bhaago!!", "duration": 3.0},
				{"speaker": "Aarav", "text": "Baarish aur kohra... main haveli se bahar aa gaya!", "duration": 3.6},
				{"speaker": "Dadi", "text": "(Upar ki khidki se...) Tu bach gaya Aarav... par tera bhai abhi bhi yahin hai.", "duration": 4.5},
				{"speaker": "ENDING 1/3", "text": "BHAAG NIKLO (Main Door Escape) — Tum zinda nikal gaye! (True Ending ke liye saare 5 notes + Basement Ritual karo.)", "duration": 6.0},
			]
		"car_escape":
			return [
				{"speaker": "Aarav", "text": "Engine start ho gaya! Seatbelt bandho... GATE TOD DO!", "duration": 3.2},
				{"speaker": "Aarav", "text": "CRASH!! Lohe ka gate toot gaya! Sadak par aa gaya hoon!", "duration": 3.8},
				{"speaker": "Aarav", "text": "Main police ko lekar wapas aata hoon Rohan... himmat rakhna!", "duration": 4.2},
				{"speaker": "ENDING 2/3", "text": "AAKHIRI SAFAR (Backyard Car Escape) — Purani car se farar! Abhi Basement ka sach baaki hai.", "duration": 6.0},
			]
		"true_ritual":
			return [
				{"speaker": "Aarav", "text": "Locket aur Purana Diya... Altar jal utha! Dadi ka shraap toot raha hai!", "duration": 3.8},
				{"speaker": "Dadi", "text": "NAHIII!! Meri taaqat khatam ho rahi hai... yeh diya bujha do!", "duration": 4.0},
				{"speaker": "Rohan", "text": "Bhaiya!! Mujhe laga main kabhi bahar nahi nikal paunga!", "duration": 3.8},
				{"speaker": "Aarav", "text": "Chal Rohan... subah ho rahi hai. Haveli ki tunnel seedha baahar jaati hai!", "duration": 4.2},
				{"speaker": "ENDING 3/3 — TRUE ENDING", "text": "ROHAN KA SACH — Tumne Dadi ka shraap tod kar apne bhai ko bacha liya! SHABAASH!", "duration": 6.5},
			]
		_:
			return [
				{"speaker": "Dadi", "text": "Paanch raatein poori hui... ab tu hamesha ke liye is haveli ka hissa hai.", "duration": 4.5},
				{"speaker": "GAME OVER", "text": "Tum pakde gaye. Dobara koshish karo aur shor se bacho!", "duration": 5.0},
			]
