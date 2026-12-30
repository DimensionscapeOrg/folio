package folio.font;

/** What a font says about itself that a page is laid out by, in 2048ths of its size. **/
typedef Measures = {
	final family:String;
	final bold:Bool;
	final italic:Bool;
	final ascent:Int;
	final descent:Int;
	final underlinePosition:Int;
	final underlineThickness:Int;
	final heights:Heights;
	/** Of the characters `Widths.CHARACTERS` lists, in that order; 0 where the font has none. **/
	final advances:String;
}

/**
	How far a font reaches above and below its baseline at each size from 8 to 255 dots, where that is more or
	less than its measures say: a letter for each size, "d" for no difference, "e" for one dot more.
**/
typedef Heights = {
	final above:String;
	final below:String;
}

/**
	How wide each letter of a font is, for a computer that does not have the font: with
	these a font that stands in for it (`StandIn`) breaks a text into the lines it was laid
	out for. Numbers only; there is nothing of the fonts themselves here.
**/
class Widths {
	/** The first and last character of each run the tables cover. **/
	static final CHARACTERS = [
		[0x20, 0x7E], [0xA0, 0xFF], [0x152, 0x153], [0x160, 0x161], [0x178, 0x178], [0x17D, 0x17E],
		[0x192, 0x192], [0x2C6, 0x2C6], [0x2DC, 0x2DC], [0x394, 0x394], [0x3BC, 0x3BC], [0x2013, 0x2014],
		[0x2018, 0x201A], [0x201C, 0x201E], [0x2020, 0x2022], [0x2026, 0x2026], [0x2030, 0x2030], [0x2039, 0x203A],
		[0x20AC, 0x20AC], [0x2122, 0x2122], [0x2212, 0x2212], [0x2248, 0x2248], [0x2264, 0x2265]
	];

	/** The widths by character of a family and style, or null for a family there is no table of. **/
	public static function of(family:String, bold:Bool, italic:Bool):Null<{measures:Measures, advance:Map<Int, Int>}> {
		for (m in TABLES) {
			if (m.family == family.toLowerCase() && m.bold == bold && m.italic == italic) {
				final numbers = m.advances.split(" ");
				final advance = new Map<Int, Int>();
				var i = 0;
				for (run in CHARACTERS) {
					for (c in run[0]...run[1] + 1) {
						final units = Std.parseInt(numbers[i++]);
						if (units != null && units > 0) {
							advance.set(c, units);
						}
					}
				}
				return {measures: m, advance: advance};
			}
		}
		return null;
	}

	static final TREBUCHET:Heights = {
		above: "fgffffeffeeeeedddffggfffffeeeefeeefffgffgggfffffeeeggfgghhggffhggfghggffhiihhghhggfhihhgghhihhiiihhi"
			+ "iihhihiiiiijiihjjjjiiihihijjkjjjjjjjkjjjjijjikjklklkkkjjjjkjkkklklklmllklkkkjjkllmmmmmllklmllklmlmlm"
			+ "onnmmlmmllkmmmnmmonnmmonnmmmmmmnooooonnonnmnonon",
		below: "effffeeeefeefeeeeeeeefeeeffeefgeeffffffgfffggfffhgffhgfgghggghgggghhgghhggiihghihhhiihhhihihijihhjii"
			+ "hjjihijiiijjjjjjjjijkjjjkjjikkjkkkjkjkkkkkkkklklkkklkkmllklllklmllllllllmmmlmnmllnmmlnnmlmnmnmnnnmmn"
			+ "nnmnonmnoonnoonnoooonooonooponpponpppoppppoppppp"
	};

	static final ARIAL:Heights = {
		above: "eeeeeeddedeeedddcdefeeeddeeddedddedddcddfeeeeddeeddddddddddccdddddcccdccddcccdccccccddccccbccddcccdc"
			+ "ccccccdccccbbcdccccbccccccccccccbbbdccccbbccbbcccbcccbbbcccccbbbcbbccbbbccbbbcbcccbbbbbbccbbbbbbbbcb"
			+ "bccbbbbabccbbbbabbbbbbbcbbbbaaccbbbbabbbabbbabbb",
		below: "deeedddddddddeddedddddeddddeddeeeddeeddddeddeeedeeeddddedddeedeeeedddedddeedeeeeeedeeddeedeeeeeeefed"
			+ "deedeeeeeeeffeeeeeeeeeeeeffeeffeeeeeeeeffeedeeeeeeeddeeddeffeeeeedddddddefeeeeedeeeedddedeeefeeeeedd"
			+ "dddeeefeeeeeddeefeeeeddeeeeeeefeeeeedeeeeeeeeeee"
	};

	static final ARIAL_BOLD:Heights = {
		above: "eeeeeeddedeeedeeeedeeeeeeeedeffeeeeedeeefefffeeeeedfffeefffeeffeffffeeffgffffeffffffggfffffefggfffgg"
			+ "fffggggggfffggggggfggggfgghgggggfgghhggghgggggghhhggghhghhhghhhhgggiihhhhghhhihhhihhhhhgiiihhhhihhii"
			+ "iiiiihhhijiiiihiiiiiiijiiiiiiijjjiiijiiiijjjjjii",
		below: "dddedddeedddeeddeedeeeedddefeeeeedeffeeeeeeeeffeeefeeeffeffffeeefgffffeeegfeeeeeeeeefeeefeeeeeeefffe"
			+ "eeeeeeffeeeffeeeffefffeeefffffffeeffeefffffeeedddffeeedcdddeedddeddddcddeeddddeddeeedddeddddeddeeedd"
			+ "dedeeeedddeedeeeedeeedddeeeeeeeddeefeeeedeeeedee"
	};

	static final ARIAL_ITALIC:Heights = {
		above: "eeeeeeddfeeeeddedddedeeedddddeeedddeddddeeeeeddddccddccceddddddddcccddccddccccccccccddccddcccddcccdc"
			+ "cccccccbccdcccdcccccccccccccbcccbbbcbccdcccbabcccbbccbbbcbbccbbbbaaccbbbccbbbcbbbbbbbbaabbbbbbbbbbcb"
			+ "bbbaabbaabbabbbaabbbbbbbaaabaabbaabbaaaaabbbaaaa",
		below: "eeeeddddddeeeeeeeedddeedeeeedeeeeeeeeeeeeeddfffeeeeeeeeeeefeedeeefeeeedddeeeeeffeeeeeddffeefffeeeeed"
			+ "ddedeeeeddddeddddedeeedddeedddeeddeeddeeeddeeeddddeddeedeeeedddeeddddceeeeddeeeddddedddeeeeeedddeedd"
			+ "deddeeeddeeeddeeedddddeeeeeeeeeddddeddefeeeeeddd"
	};

	static final ARIAL_BOLD_ITALIC:Heights = {
		above: "eedeeeddedeeeddddddfeedddedddeddeedddddefeeedddeeddeedeeeedddfeeeeedeeedeeeeeeeeddeffeeeedeeefeeefee"
			+ "eeeeeffeeeeeeeffeeeffeeefefffgfffffggggffggfffggggggfffghggggfggggfgghgggggfghhgggghgggggghhhggggghh"
			+ "hhghhhggghihhhhgghhihhhhhhhhhghiihhhhhhhhihhhiih",
		below: "dddddddddddeeeddeddddeedddeeddeeedeeeddddedeeeedeeedddeeeeeeedeeeeeeeedeeeedeeefeeeeedeefeeeeeeeefee"
			+ "effeeeeeeeeffeeeffeeeeeefffeefffefffeeeffeedeeeeeeeddeddddddedddddddddddddddddeddddddddddddeeddddddd"
			+ "deddddeddddeddeeeddddddeeedddeedddeeeeeeddddedee"
	};

	static final TABLES:Array<Measures> = [
		{
			family: "trebuchet ms",
			bold: false,
			italic: false,
			heights: TREBUCHET,
			ascent: 1923,
			descent: -455,
			underlinePosition: -261,
			underlineThickness: 127,
			advances: "617 752 665 1074 1074 1229 1446 327 752 752 752 1074 752 752 752 1074 1074 1074 1074 1074 1074 1074 "
				+ "1074 1074 1074 1074 752 752 1074 1074 1074 752 1578 1208 1159 1225 1256 1097 1075 1385 1340 570 976 "
				+ "1179 1037 1453 1307 1380 1142 1384 1192 985 1189 1328 1203 1745 1140 1168 1127 752 728 752 1074 1074 "
				+ "1074 1076 1141 1014 1141 1117 757 1028 1119 584 751 1033 604 1700 1119 1099 1141 1141 796 829 812 1119 "
				+ "1003 1524 1026 1010 972 752 1074 752 1074 617 752 1074 1074 1074 1168 1074 929 1074 1460 752 1074 1074 "
				+ "752 1460 1074 1074 1074 924 929 1074 1119 1074 752 1074 924 752 1074 1668 1668 1668 752 1208 1208 1208 "
				+ "1208 1208 1208 1775 1225 1097 1097 1097 1097 570 570 570 570 1256 1307 1380 1380 1380 1380 1380 1074 "
				+ "1345 1328 1328 1328 1328 1168 1138 1119 1076 1076 1076 1076 1076 1076 1788 1014 1117 1117 1117 1117 584 "
				+ "584 584 584 1125 1119 1099 1099 1099 1099 1099 1074 1117 1119 1119 1119 1119 1010 1133 1010 2034 1893 "
				+ "985 829 1168 1127 972 795 1074 1074 1198 1119 752 1504 752 752 752 1074 1074 1074 940 940 1074 1504 "
				+ "1869 752 752 1074 1300 1074 1074 1074 1074"
		},
		{
			family: "trebuchet ms",
			bold: true,
			italic: false,
			heights: TREBUCHET,
			ascent: 1923,
			descent: -455,
			underlinePosition: -261,
			underlineThickness: 200,
			advances: "617 752 751 1200 1200 1401 1446 470 752 752 885 1200 752 752 752 799 1200 1200 1200 1200 1200 1200 1200 "
				+ "1200 1200 1200 752 752 1200 1200 1200 897 1578 1297 1219 1253 1316 1165 1195 1375 1400 570 1091 1264 "
				+ "1132 1526 1367 1440 1202 1452 1251 1047 1253 1388 1273 1810 1230 1256 1147 823 728 823 1200 1200 1200 "
				+ "1091 1191 1048 1189 1177 757 1028 1214 611 751 1122 604 1760 1209 1159 1193 1196 875 882 812 1210 1080 "
				+ "1605 1131 1093 1082 888 1200 888 1200 617 752 1200 1074 1200 1168 1200 929 1200 1460 879 1200 1200 752 "
				+ "1460 1200 1200 1200 924 929 1200 1120 1074 752 1200 924 879 1200 1668 1668 1668 897 1297 1297 1297 1297 "
				+ "1297 1297 1915 1253 1165 1165 1165 1165 570 570 570 570 1316 1367 1440 1440 1440 1440 1440 1200 1400 "
				+ "1388 1388 1388 1388 1256 1142 1119 1091 1091 1091 1091 1091 1091 1767 1048 1177 1177 1177 1177 611 611 "
				+ "611 611 1159 1209 1159 1159 1159 1159 1159 1200 1159 1210 1210 1210 1210 1093 1193 1093 2055 1886 1047 "
				+ "882 1256 1147 1082 795 1200 1200 1198 1120 752 1504 752 752 752 1200 1200 1074 940 940 1074 1504 2121 "
				+ "752 752 1200 1319 1200 1200 1200 1200"
		},
		{
			family: "trebuchet ms",
			bold: false,
			italic: true,
			heights: TREBUCHET,
			ascent: 1923,
			descent: -455,
			underlinePosition: -261,
			underlineThickness: 127,
			advances: "617 752 665 1074 985 1229 1446 327 752 752 752 1074 752 752 752 1074 1074 1074 1074 1074 1074 1074 1074 "
				+ "1074 1074 1074 752 752 1074 1074 1074 752 1578 1251 1159 1225 1256 1097 1075 1385 1340 570 976 1179 "
				+ "1037 1559 1307 1380 1113 1380 1192 985 1189 1328 1203 1745 1140 1168 1127 752 728 752 1074 1074 1074 "
				+ "1076 1141 942 1141 1100 822 1028 1141 628 751 1033 656 1700 1119 1099 1141 1141 853 829 860 1140 1003 "
				+ "1524 1026 1010 972 752 1074 752 1074 617 752 1074 1084 1074 1140 1074 929 1074 1460 927 1074 1074 752 "
				+ "1460 1074 1074 1074 924 924 1074 1140 1226 752 1074 924 940 1074 1668 1668 1668 752 1251 1251 1251 1251 "
				+ "1251 1251 1775 1225 1097 1097 1097 1097 570 570 570 570 1256 1307 1380 1380 1380 1380 1380 1074 1380 "
				+ "1328 1328 1328 1328 1168 1113 1119 1076 1076 1076 1076 1076 1076 1730 942 1100 1100 1100 1100 628 628 "
				+ "628 628 1125 1119 1099 1099 1099 1099 1099 1074 1099 1140 1140 1140 1140 1010 1141 1010 2034 1825 985 "
				+ "829 1168 1127 972 822 1074 1074 1198 1140 752 1504 752 752 752 1074 1074 1074 940 940 1074 1504 1869 "
				+ "752 752 1074 1300 1074 1074 1074 1074"
		},
		{
			family: "trebuchet ms",
			bold: true,
			italic: true,
			heights: TREBUCHET,
			ascent: 1923,
			descent: -455,
			underlinePosition: -261,
			underlineThickness: 200,
			advances: "617 752 800 1200 1200 1500 1446 617 752 752 885 1200 752 752 752 813 1200 1200 1200 1200 1200 1200 1200 "
				+ "1200 1200 1200 752 752 1200 1200 1200 813 1578 1257 1208 1255 1295 1215 1199 1385 1389 570 1021 1331 "
				+ "1082 1610 1352 1438 1195 1576 1277 1027 1403 1355 1399 1897 1345 1400 1252 994 978 994 1200 1200 1200 "
				+ "1214 1215 1009 1215 1130 840 1096 1151 669 794 1105 655 1700 1151 1167 1226 1226 915 940 897 1141 1131 "
				+ "1584 1179 1155 1091 994 1200 994 1200 617 752 1200 1200 1200 1200 1200 1200 1200 1460 876 1074 1200 752 "
				+ "1460 1200 1200 1200 952 949 1200 1141 1200 752 1200 980 888 1074 1796 1796 1796 752 1257 1257 1257 1257 "
				+ "1257 1257 1965 1255 1215 1215 1215 1215 570 570 570 570 1340 1352 1438 1438 1438 1438 1438 1200 1438 "
				+ "1355 1355 1355 1355 1400 1150 1182 1214 1214 1214 1214 1214 1214 1830 1009 1130 1130 1130 1130 669 669 "
				+ "669 669 1167 1151 1167 1167 1167 1167 1167 1200 1167 1141 1141 1141 1141 1155 1226 1155 2167 1900 1027 "
				+ "940 1400 1252 1091 1200 1200 1200 1198 1141 752 1504 752 752 752 1200 1200 1200 940 940 1074 1504 2135 "
				+ "752 752 1200 1319 1200 1200 1200 1200"
		},
		{
			family: "arial",
			bold: false,
			italic: false,
			heights: ARIAL,
			ascent: 1854,
			descent: -434,
			underlinePosition: -217,
			underlineThickness: 150,
			advances: "569 569 727 1139 1139 1821 1366 391 682 682 797 1196 569 682 569 569 1139 1139 1139 1139 1139 1139 1139 "
				+ "1139 1139 1139 569 569 1196 1196 1196 1139 2079 1366 1366 1479 1479 1366 1251 1593 1479 569 1024 1366 "
				+ "1139 1706 1479 1593 1366 1593 1479 1366 1251 1479 1366 1933 1366 1366 1251 569 569 569 961 1139 682 "
				+ "1139 1139 1024 1139 1139 569 1139 1139 455 455 1024 455 1706 1139 1139 1139 1139 682 1024 569 1139 1024 "
				+ "1479 1024 1024 1024 684 532 684 1196 569 682 1139 1139 1139 1139 532 1139 682 1509 758 1139 1196 682 "
				+ "1509 1131 819 1124 682 682 682 1180 1100 682 682 682 748 1139 1708 1708 1708 1251 1366 1366 1366 1366 "
				+ "1366 1366 2048 1479 1366 1366 1366 1366 569 569 569 569 1479 1479 1593 1593 1593 1593 1593 1196 1593 "
				+ "1479 1479 1479 1479 1366 1366 1251 1139 1139 1139 1139 1139 1139 1821 1024 1139 1139 1139 1139 569 569 "
				+ "569 569 1139 1139 1139 1139 1139 1139 1139 1124 1251 1139 1139 1139 1139 1024 1139 1024 2048 1933 1366 "
				+ "1024 1366 1251 1024 1139 682 682 1368 1180 1139 2048 455 455 455 682 682 682 1139 1139 717 2048 2048 "
				+ "682 682 1139 2048 1196 1124 1124 1124"
		},
		{
			family: "arial",
			bold: true,
			italic: false,
			heights: ARIAL_BOLD,
			ascent: 1854,
			descent: -434,
			underlinePosition: -217,
			underlineThickness: 215,
			advances: "569 682 971 1139 1139 1821 1479 487 682 682 797 1196 569 682 569 569 1139 1139 1139 1139 1139 1139 1139 "
				+ "1139 1139 1139 682 682 1196 1196 1196 1251 1997 1479 1479 1479 1479 1366 1251 1593 1479 569 1139 1479 "
				+ "1251 1706 1479 1593 1366 1593 1479 1366 1251 1479 1366 1933 1366 1366 1251 682 569 682 1196 1139 682 "
				+ "1139 1251 1139 1251 1139 682 1251 1251 569 569 1139 569 1821 1251 1251 1251 1251 797 1139 682 1251 1139 "
				+ "1593 1139 1139 1024 797 573 797 1196 569 682 1139 1139 1139 1139 573 1139 682 1509 758 1139 1196 682 "
				+ "1509 1131 819 1124 682 682 682 1180 1139 682 682 682 748 1139 1708 1708 1708 1251 1479 1479 1479 1479 "
				+ "1479 1479 2048 1479 1366 1366 1366 1366 569 569 569 569 1479 1479 1593 1593 1593 1593 1593 1196 1593 "
				+ "1479 1479 1479 1479 1366 1366 1251 1139 1139 1139 1139 1139 1139 1821 1139 1139 1139 1139 1139 569 569 "
				+ "569 569 1251 1251 1251 1251 1251 1251 1251 1124 1251 1251 1251 1251 1251 1139 1251 1139 2048 1933 1366 "
				+ "1139 1366 1251 1024 1139 682 682 1472 1253 1139 2048 569 569 569 1024 1024 1024 1139 1139 717 2048 2048 "
				+ "682 682 1139 2048 1196 1124 1124 1124"
		},
		{
			family: "arial",
			bold: false,
			italic: true,
			heights: ARIAL_ITALIC,
			ascent: 1854,
			descent: -434,
			underlinePosition: -217,
			underlineThickness: 150,
			advances: "569 569 727 1139 1139 1821 1366 391 682 682 797 1196 569 682 569 569 1139 1139 1139 1139 1139 1139 1139 "
				+ "1139 1139 1139 569 569 1196 1196 1196 1139 2079 1366 1366 1479 1479 1366 1251 1593 1479 569 1024 1366 "
				+ "1139 1706 1479 1593 1366 1593 1479 1366 1251 1479 1366 1933 1366 1366 1251 569 569 569 961 1139 682 "
				+ "1139 1139 1024 1139 1139 569 1139 1139 455 455 1024 455 1706 1139 1139 1139 1139 682 1024 569 1139 1024 "
				+ "1479 1024 1024 1024 684 532 684 1196 569 682 1139 1139 1139 1139 532 1139 682 1509 758 1139 1196 682 "
				+ "1509 1131 819 1124 682 682 682 1180 1100 682 682 682 748 1139 1708 1708 1708 1251 1366 1366 1366 1366 "
				+ "1366 1366 2048 1479 1366 1366 1366 1366 569 569 569 569 1479 1479 1593 1593 1593 1593 1593 1196 1593 "
				+ "1479 1479 1479 1479 1366 1366 1251 1139 1139 1139 1139 1139 1139 1821 1024 1139 1139 1139 1139 569 569 "
				+ "569 569 1139 1139 1139 1139 1139 1139 1139 1124 1251 1139 1139 1139 1139 1024 1139 1024 2048 1933 1366 "
				+ "1024 1366 1251 1024 1139 682 682 1374 1122 1139 2048 455 455 455 682 682 682 1139 1139 717 2048 2048 "
				+ "682 682 1139 2048 1196 1124 1124 1124"
		},
		{
			family: "arial",
			bold: true,
			italic: true,
			heights: ARIAL_BOLD_ITALIC,
			ascent: 1854,
			descent: -434,
			underlinePosition: -217,
			underlineThickness: 215,
			advances: "569 682 971 1139 1139 1821 1479 487 682 682 797 1196 569 682 569 569 1139 1139 1139 1139 1139 1139 1139 "
				+ "1139 1139 1139 682 682 1196 1196 1196 1251 1997 1479 1479 1479 1479 1366 1251 1593 1479 569 1139 1479 "
				+ "1251 1706 1479 1593 1366 1593 1479 1366 1251 1479 1366 1933 1366 1366 1251 682 569 682 1196 1139 682 "
				+ "1139 1251 1139 1251 1139 682 1251 1251 569 569 1139 569 1821 1251 1251 1251 1251 797 1139 682 1251 1139 "
				+ "1593 1139 1139 1024 797 573 797 1196 569 682 1139 1139 1139 1139 573 1139 682 1509 758 1139 1196 682 "
				+ "1509 1131 819 1124 682 682 682 1180 1139 682 682 682 748 1139 1708 1708 1708 1251 1479 1479 1479 1479 "
				+ "1479 1479 2048 1479 1366 1366 1366 1366 569 569 569 569 1479 1479 1593 1593 1593 1593 1593 1196 1593 "
				+ "1479 1479 1479 1479 1366 1366 1251 1139 1139 1139 1139 1139 1139 1821 1139 1139 1139 1139 1139 569 569 "
				+ "569 569 1251 1251 1251 1251 1251 1251 1251 1124 1251 1251 1251 1251 1251 1139 1251 1139 2048 1933 1366 "
				+ "1139 1366 1251 1024 1139 682 682 1375 1235 1139 2048 569 569 569 1024 1024 1024 1139 1139 717 2048 2048 "
				+ "682 682 1139 2048 1196 1124 1124 1124"
		}
	];
}
