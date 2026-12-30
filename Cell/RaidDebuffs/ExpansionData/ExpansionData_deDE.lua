---------------------------------------------------------------------
-- File: Cell\RaidDebuffs\ExpansionData\ExpansionData_deDE.lua
-- Author: enderneko (enderneko-dev@outlook.com)
-- Created : 2023-09-03 19:32:02 +08:00
-- Modified: 2024-06-01 19:58 +08:00
---------------------------------------------------------------------

if not LOCALE_deDE then return end

Cell_ExpansionData.instanceNames = {
    [753] = "Archavons Kammer",
    [755] = "Das Obsidiansanktum",
    [756] = "Das Auge der Ewigkeit",
    [757] = "Prüfung des Kreuzfahrers",
    [760] = "Onyxias Hort",
    [758] = "Die Eiskronenzitadelle",
    [761] = "Das Rubinsanktum",
    [746] = "Gruuls Unterschlupf",
    [747] = "Magtheridons Kammer",
    [748] = "Höhle des Schlangenschreins",
    [749] = "Festung der Stürme",
    [750] = "Hyjalgipfel",
    [751] = "Der Schwarze Tempel",
    [752] = "Sonnenbrunnenplateau",
    [741] = "Der Geschmolzene Kern",
    [742] = "Pechschwingenhort",
    [743] = "Ruinen von Ahn'Qiraj",
}

Cell_ExpansionData.bossNames = {
    -- Vault of Archavon
    [1597] = "Archavon der Steinwächter",
    [1598] = "Emalon der Sturmwächter",
    [1599] = "Koralon der Flammenwächter",
    [1600] = "Toravon der Eiswächter",

    -- Naxxramas
    [1602] = "Großwitwe Faerlina",
    [1604] = "Noth der Seuchenfürst",
    [1605] = "Heigan der Unreine",
    [1607] = "Instrukteur Razuvious",
    [1608] = "Gothik der Ernter",
    [1609] = "Die Vier Reiter",
    [1610] = "Flickwerk",
    [1614] = "Saphiron",

    -- Ulduar
    [1637] = "Flammenleviathan",
    [1638] = "Ignis, Meister des Eisenwerks",
    [1639] = "Klingenschuppe",
    [1640] = "XT-002 Dekonstruktor",
    [1641] = "Die Versammlung des Eisens",
    [1650] = "Algalon der Beobachter",

    -- Trial of the Crusader
    [1618] = "Die Bestien von Nordend",
    [1620] = "Champions der Allianz",
    [1622] = "Zwillingsval'kyr",

    -- Icecrown Citadel
    [1624] = "Lord Mark'gar",
    [1625] = "Lady Todeswisper",
    [1627] = "Kanonenschiffsschlacht von Eiskrone",
    [1628] = "Todesbringer Saurfang",
    [1629] = "Fauldarm",
    [1630] = "Modermiene",
    [1631] = "Professor Seuchenmord",
    [1632] = "Rat der Blutprinzen",
    [1633] = "Blutkönigin Lana'thel",
    [1634] = "Valithria Traumwandler",
    [1636] = "Der Lichkönig",

    -- Karazhan
    [1552] = "Bedienstetenunterkünfte",
    [1553] = "Attumen der Jäger",
    [1555] = "Tugendhafte Maid",
    [1556] = "Opernsaal",
    [1557] = "Der Kurator",
    [1559] = "Arans Schemen",
    [1560] = "Terestian Siechhuf",
    [1561] = "Nethergroll",
    [1764] = "Das Schachspiel",
    [1563] = "Prinz Malchezaar",

    -- Gruul's Lair
    [1564] = "Hochkönig Maulgar",
    [1565] = "Gruul der Drachenschlächter",

    -- Serpentshrine Cavern
    [1567] = "Hydross der Unstete",
    [1568] = "Das Grauen aus der Tiefe",
    [1569] = "Leotheras der Blinde",
    [1570] = "Tiefenlord Karathress",
    [1571] = "Morogrim Gezeitenwandler",

    -- Tempest Keep
    [1574] = "Leerhäscher",
    [1575] = "Hochastromantin Solarian",
    [1576] = "Kael'thas Sonnenwanderer",

    -- Hyjal Summit
    [1577] = "Furor Winterfrost",

    -- Black Temple
    [1582] = "Oberster Kriegsfürst Naj'entus",
    [1584] = "Akamas Schemen",
    [1585] = "Teron Blutschatten",
    [1586] = "Gurtogg Siedeblut",
    [1587] = "Reliquiar der Seelen",
    [1588] = "Mutter Shahraz",
    [1589] = "Der Rat der Illidari",
    [1590] = "Illidan Sturmgrimm",

    -- Sunwell Plateau
    [1593] = "Teufelsruch",
    [1594] = "Die Eredarzwillinge",

    -- Molten Core
    [1525] = "Sulfuronherold",
    [1526] = "Golemagg der Verbrenner",
    [1527] = "Majordomus Exekutus",

    -- Blackwing Lair
    [1529] = "Feuerkralle der Ungezähmte",
    [1530] = "Vaelastrasz der Verdorbene",
    [1531] = "Brutwächter Dreschbringer",
    [1532] = "Feuerschwinge",
    [1533] = "Schattenschwinge",
    [1534] = "Flammenmaul",

    -- Ruins of Ahn'Qiraj
    [1540] = "Buru der Verschlinger",
    [1541] = "Ayamiss die Jägerin",
    [1542] = "Ossirian der Narbenlose",

    -- Ahn'Qiraj
    [1543] = "Der Prophet Skeram",
    [1547] = "Adel der Silithiden",
    [1544] = "Schlachtwache Sartura",
    [1545] = "Fankriss der Unnachgiebige",
    [1546] = "Prinzessin Huhuran",
    [1549] = "Die Zwillingsimperatoren",

    -- Blackfathom Deeps
    [426] = "Unterwerfer Kor'ul",
    [447] = "Wächter der Tiefe",
    [1144] = "Scharfrichter Gor",
    [437] = "Zwielichtfürst Bathiel",

    -- Razorfen Downs
    [1143] = "Schwämmerl",
    [1146] = "Todessprecher Schwarzdorn",

    -- Razorfen Kraul
    [896] = "Jäger Knochenhauer",
    [899] = "Oberanführer Rammhauer",
    [900] = "Groyat der blinde Jäger",
}
