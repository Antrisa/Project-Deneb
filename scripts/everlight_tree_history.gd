extends RefCounted

# The 13 Dec landscape moved 43 trees. Old saves keep the felling day by
# coordinate. Match each previous tree to a unique site of the same species
# in its sector. The remaining Timber Reach tree and all permanent "log:"
# keys stayed in place. Keep this independent of generator and spawn order.
const MOVED := {
	"tidelight:60:84": "tidelight:55:80",
	"tidelight:52:77": "tidelight:50:76",
	"tidelight:99:94": "tidelight:78:90",
	"tidelight:91:79": "tidelight:59:78",
	"tidelight:52:90": "tidelight:28:79",
	"tidelight:98:82": "tidelight:72:77",
	"tidelight:112:53": "tidelight:115:53",
	"tidelight:120:92": "tidelight:111:91",
	"tidelight:136:86": "tidelight:111:84",
	"tidelight:121:69": "tidelight:120:70",
	"tidelight:114:65": "tidelight:123:61",
	"timber:48:37": "timber:47:36",
	"timber:71:19": "timber:79:17",
	"timber:32:40": "timber:28:42",
	"timber:21:28": "timber:27:14",
	"timber:66:26": "timber:34:18",
	"timber:53:34": "timber:40:27",
	"timber:34:20": "timber:33:8",
	"timber:52:40": "timber:50:37",
	"timber:17:34": "timber:5:23",
	"timber:83:30": "timber:75:35",
	"timber:62:16": "timber:38:7",
	"upperlake:51:52": "upperlake:50:37",
	"upperlake:55:55": "upperlake:54:48",
	"upperlake:63:55": "upperlake:66:39",
	"upperlake:83:44": "upperlake:75:38",
	"nightfall:25:27": "nightfall:43:32",
	"nightfall:17:31": "nightfall:27:28",
	"nightfall:57:36": "nightfall:62:33",
	"nightfall:32:35": "nightfall:49:38",
	"nightfall:33:29": "nightfall:62:17",
	"nightfall:20:17": "nightfall:40:6",
	"nightfall2:29:18": "nightfall2:40:12",
	"nightfall2:20:18": "nightfall2:15:8",
	"nightfall2:53:8": "nightfall2:62:5",
	"nightfall2:56:18": "nightfall2:75:5",
	"nightfall3:21:20": "nightfall3:8:11",
	"nightfall3:38:6": "nightfall3:43:38",
	"nightfall3:26:23": "nightfall3:30:32",
	"nightfall3:25:44": "nightfall3:45:49",
	"nightfall4:9:30": "nightfall4:11:45",
	"nightfall4:34:42": "nightfall4:36:26",
	"nightfall4:14:48": "nightfall4:24:54",
}


static func restore(saved: Variant) -> Dictionary:
	if not saved is Dictionary:
		return {}
	var cuts: Dictionary = saved.duplicate()
	for old in MOVED:
		if not cuts.has(old):
			continue
		var site: String = MOVED[old]
		# A save made on both maps can contain both keys. Keep the later cut.
		var day := int(cuts[old])
		cuts[site] = maxi(day, int(cuts.get(site, day)))
		cuts.erase(old)
	return cuts
