---------------------------------------------------------------------
-- File: Cell\RaidDebuffs\ExpansionData\ExpansionData_frFR.lua
-- Author: enderneko (enderneko-dev@outlook.com)
-- Created : 2023-09-03 19:52:19 +08:00
-- Modified: 2024-06-01 19:56 +08:00
---------------------------------------------------------------------

if not LOCALE_frFR then return end

Cell_ExpansionData.instanceNames = {
    [753] = "Caveau d'Archavon",
    [755] = "Le sanctum Obsidien",
    [756] = "L'Œil de l'éternité",
    [757] = "L'épreuve du croisé",
    [760] = "Repaire d'Onyxia",
    [758] = "Citadelle de la Couronne de glace",
    [761] = "Le sanctum Rubis",
    [746] = "Repaire de Gruul",
    [747] = "Le repaire de Magtheridon",
    [748] = "Caverne du sanctuaire du Serpent",
    [749] = "Donjon de la tempête",
    [750] = "Sommet d'Hyjal",
    [751] = "Le Temple noir",
    [752] = "Plateau du Puits de soleil",
    [741] = "Cœur du Magma",
    [742] = "Repaire de l'Aile noire",
    [743] = "Ruines d'Ahn'Qiraj",
}

Cell_ExpansionData.bossNames = {
    -- Vault of Archavon
    [1597] = "Archavon le Gardien des pierres",
    [1598] = "Emalon le Guetteur d'orage",
    [1599] = "Koralon le Veilleur des flammes",
    [1600] = "Toravon la Sentinelle de glace",

    -- Naxxramas
    [1602] = "Grande veuve Faerlina",
    [1604] = "Noth le Porte-Peste",
    [1605] = "Heigan l'Impur",
    [1606] = "Horreb",
    [1607] = "Instructeur Razuvious",
    [1608] = "Gothik le Moissonneur",
    [1609] = "Les quatre cavaliers",
    [1610] = "Le Recousu",
    [1614] = "Saphiron",

    -- Ulduar
    [1637] = "Léviathan des flammes",
    [1638] = "Ignis le maître de la Fournaise",
    [1639] = "Tranchécaille",
    [1640] = "Déconstructeur XT-002",
    [1641] = "L'assemblée du Fer",
    [1648] = "Général Vezax",
    [1650] = "Algalon l'Observateur",

    -- Trial of the Crusader
    [1618] = "Les bêtes du Norfendre",
    [1619] = "Seigneur Jaraxxus",
    [1620] = "Champions de l'Alliance",
    [1622] = "Jumelles val'kyrs",

    -- Icecrown Citadel
    [1624] = "Seigneur Gargamoelle",
    [1625] = "Dame Murmemort",
    [1627] = "Bataille des canonnières de la Couronne de glace",
    [1628] = "Porte-mort Saurcroc",
    [1629] = "Pulentraille",
    [1630] = "Trognepus",
    [1631] = "Professeur Putricide",
    [1632] = "Conseil des princes de sang",
    [1633] = "Reine de sang Lana'thel",
    [1634] = "Valithria Marcherêve",
    [1636] = "Le roi-liche",

    -- Karazhan
    [1552] = "Quartiers des serviteurs",
    [1553] = "Attumen le Veneur",
    [1555] = "Damoiselle de vertu",
    [1556] = "L'Opéra",
    [1557] = "Le Conservateur",
    [1559] = "Ombre d'Aran",
    [1560] = "Terestian Malsabot",
    [1561] = "Dédain-du-Néant",
    [1764] = "Évènement de l'échiquier",

    -- Gruul's Lair
    [1564] = "Haut Roi Maulgar",
    [1565] = "Gruul le Tue-Dragon",

    -- Serpentshrine Cavern
    [1567] = "Hydross l'Instable",
    [1568] = "Le Rôdeur d'En bas",
    [1569] = "Leotheras l'Aveugle",
    [1570] = "Seigneur des fonds Karathress",
    [1571] = "Morogrim Marcheur-des-flots",
    [1572] = "Dame Vashj",

    -- Tempest Keep
    [1574] = "Saccageur du Vide",
    [1575] = "Grande astromancienne Solarian",
    [1576] = "Kael'thas Haut-Soleil",

    -- Hyjal Summit
    [1577] = "Rage Froidhiver",

    -- Black Temple
    [1582] = "Grand seigneur de guerre Naj'entus",
    [1584] = "Ombre d'Akama",
    [1585] = "Teron Fielsang",
    [1586] = "Gurtogg Fièvresang",
    [1587] = "Reliquaire des âmes",
    [1588] = "Mère Shahraz",
    [1589] = "Le conseil illidari",
    [1590] = "Illidan Hurlorage",

    -- Sunwell Plateau
    [1593] = "Gangrebrume",
    [1594] = "Les jumelles érédars",

    -- Molten Core
    [1525] = "Messager de Sulfuron",
    [1526] = "Golemagg l'Incinérateur",
    [1527] = "Chambellan Executus",

    -- Blackwing Lair
    [1529] = "Tranchetripe l'Indompté",
    [1530] = "Vaelastrasz le Corrompu",
    [1531] = "Seigneur des couvées Lanistaire",
    [1532] = "Gueule-de-feu",
    [1533] = "Rochébène",

    -- Ruins of Ahn'Qiraj
    [1538] = "Général Rajaxx",
    [1540] = "Buru Grandgosier",
    [1541] = "Ayamiss le Chasseur",
    [1542] = "Ossirian l'Intouché",

    -- Ahn'Qiraj
    [1543] = "Le prophète Skeram",
    [1547] = "Famille royale silithide",
    [1544] = "Garde de guerre Sartura",
    [1545] = "Fankriss l'Inflexible",
    [1546] = "Princesse Huhuran",
    [1549] = "Les Empereurs jumeaux",

    -- Blackfathom Deeps
    [426] = "Subjugateur Kor'ul",
    [447] = "Gardien des profondeurs",
    [1144] = "Exécuteur Carnage",
    [437] = "Seigneur du Crépuscule Bathiel",

    -- Razorfen Downs
    [1143] = "Bouillegrume",
    [1146] = "Nécrorateur Noirépine",

    -- Razorfen Kraul
    [896] = "Chasseur Ossathure",
    [899] = "Seigneur de guerre Brusquebroche",
    [900] = "Groyat, le chasseur aveugle",
}
