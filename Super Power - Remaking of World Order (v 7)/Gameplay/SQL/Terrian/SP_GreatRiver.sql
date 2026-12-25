-- Great River feature (renderer-side prototype; gameplay rules are added separately).
-- The server renderer derives the feature type from Features.ArtDefineTag:
--   ART_DEF_FEATURE_SP_GREAT_RIVER -> FEATURE_SP_GREAT_RIVER
-- and uses that to draw the land banks and procedural river ribbon.
-- The ArtDefine_Landmarks model row is intentionally omitted: the EXE must not draw
-- the old overlay mesh on these plots; the SP64 server owns their rendering.

INSERT INTO Language_en_US (Tag, Text) VALUES
	('TXT_KEY_FEATURE_SP_GREAT_RIVER', 'Great River'),
	('TXT_KEY_FEATURE_SP_GREAT_RIVER_TEXT', 'A broad river that runs through the tile rather than along its edges.'),
	('TXT_KEY_FEATURE_SP_GREAT_RIVER_HELP', 'Great River');

INSERT INTO Language_zh_CN (Tag, Text) VALUES
	('TXT_KEY_FEATURE_SP_GREAT_RIVER', '大河'),
	('TXT_KEY_FEATURE_SP_GREAT_RIVER_TEXT', '一条宽阔的河流，穿过地块中部而不是沿六边形边缘流动。'),
	('TXT_KEY_FEATURE_SP_GREAT_RIVER_HELP', '大河'),
	('TXT_KEY_IMPROVEMENT_SP_FERRY', '渡口'),
	('TXT_KEY_IMPROVEMENT_SP_FERRY_HELP', '渡口：陆军不需要登船即可通过大河，但通过后会耗尽全部移动力。'),
	('TXT_KEY_IMPROVEMENT_SP_BRIDGE', '大桥'),
	('TXT_KEY_IMPROVEMENT_SP_BRIDGE_HELP', '大桥：陆军不需要登船即可通过大河，并视同道路（有铁路科技时视同铁路）。'),
	('TXT_KEY_BUILD_SP_FERRY', '建造渡口'),
	('TXT_KEY_BUILD_SP_FERRY_HELP', '在大河上建造渡口。'),
	('TXT_KEY_BUILD_SP_BRIDGE', '建造大桥'),
	('TXT_KEY_BUILD_SP_BRIDGE_HELP', '在大河上建造大桥。');

INSERT INTO Language_zh_Hant_HK (Tag, Text) VALUES
	('TXT_KEY_FEATURE_SP_GREAT_RIVER', '大河'),
	('TXT_KEY_FEATURE_SP_GREAT_RIVER_TEXT', '一條寬闊的河流，穿過地塊中部而不是沿六邊形邊緣流動。'),
	('TXT_KEY_FEATURE_SP_GREAT_RIVER_HELP', '大河');

INSERT INTO Features
	(Type, Description, Civilopedia, Help, AddsFreshWater, Movement, NukeImmune, YieldNotAdditive,
	 Rough, NoImprovement, ArtDefineTag, PortraitIndex, IconAtlas, EffectTypeTag)
VALUES
	('FEATURE_SP_GREAT_RIVER', 'TXT_KEY_FEATURE_SP_GREAT_RIVER', 'TXT_KEY_FEATURE_SP_GREAT_RIVER_TEXT',
	 'TXT_KEY_FEATURE_SP_GREAT_RIVER_HELP', 1, 0, 1, 0, 0, 0,
	 'ART_DEF_FEATURE_SP_GREAT_RIVER', 14, 'TERRAIN_ATLAS', 'WATER');

-- The Great River is water for units: land units must embark to enter it and
-- ships may sail on it. IsBigRiver drives the MPDLL's water/river-unit rules.
UPDATE Features SET IsBigRiver = 1 WHERE Type = 'FEATURE_SP_GREAT_RIVER';

INSERT INTO ArtDefine_LandmarkTypes (Type, LandmarkType, FriendlyName)
VALUES ('ART_DEF_FEATURE_SP_GREAT_RIVER', 'Resource', 'SP_GREAT_RIVER');

INSERT INTO Language_en_US (Tag, Text) VALUES
	('TXT_KEY_IMPROVEMENT_SP_FERRY', 'Ferry'),
	('TXT_KEY_IMPROVEMENT_SP_FERRY_HELP', 'Ferry: land units cross a Great River without embarking, but spend all remaining movement.'),
	('TXT_KEY_IMPROVEMENT_SP_BRIDGE', 'Great Bridge'),
	('TXT_KEY_IMPROVEMENT_SP_BRIDGE_HELP', 'Great Bridge: land units cross a Great River without embarking and move as on a road (railroad with Railroad).'),
	('TXT_KEY_BUILD_SP_FERRY', 'Build Ferry'),
	('TXT_KEY_BUILD_SP_FERRY_HELP', 'Build a ferry on a Great River.'),
	('TXT_KEY_BUILD_SP_BRIDGE', 'Build Great Bridge'),
	('TXT_KEY_BUILD_SP_BRIDGE_HELP', 'Build a Great Bridge on a Great River.');

INSERT INTO Improvements
	(Type, Description, Civilopedia, Help, ArtDefineTag, Water, AllowsWalkWater, PillageGold, GreatRiverFerry,
	 BuildableOnResources, Permanent, NoTwoAdjacent, RequiresXAdjacentLand, PortraitIndex, IconAtlas)
VALUES
	('IMPROVEMENT_SP_FERRY', 'TXT_KEY_IMPROVEMENT_SP_FERRY', 'TXT_KEY_IMPROVEMENT_SP_FERRY_HELP',
	 'TXT_KEY_IMPROVEMENT_SP_FERRY_HELP', 'ART_DEF_IMPROVEMENT_PONTOON_BRIDGE', 1, 1, 0, 1,
	 1, 0, 0, -1, 5, 'SP_IMPROVEMENTS_ATLAS'),
	('IMPROVEMENT_SP_BRIDGE', 'TXT_KEY_IMPROVEMENT_SP_BRIDGE', 'TXT_KEY_IMPROVEMENT_SP_BRIDGE_HELP',
	 'TXT_KEY_IMPROVEMENT_SP_BRIDGE_HELP', 'ART_DEF_IMPROVEMENT_PONTOON_BRIDGE', 1, 1, 0, 0,
	 1, 0, 0, -1, 5, 'SP_IMPROVEMENTS_ATLAS');

-- The bridge improvement lets land units cross a Great River as if on a road.
UPDATE Improvements SET GreatRiverBridge = 1 WHERE Type = 'IMPROVEMENT_SP_BRIDGE';

INSERT INTO Improvement_ValidFeatures (ImprovementType, FeatureType)
VALUES
	('IMPROVEMENT_SP_FERRY', 'FEATURE_SP_GREAT_RIVER'),
	('IMPROVEMENT_SP_BRIDGE', 'FEATURE_SP_GREAT_RIVER');

INSERT INTO Builds
	(Type, Description, Help, Recommendation, PrereqTech, ImprovementType, Time, Kill, HotKey, OrderPriority,
	 EntityEvent, Water, CanBeEmbarked, IconAtlas, IconIndex, ShowInPedia, ShowInTechTree)
VALUES
	('BUILD_SP_FERRY', 'TXT_KEY_BUILD_SP_FERRY', 'TXT_KEY_BUILD_SP_FERRY_HELP', 'TXT_KEY_BUILD_SP_FERRY_HELP',
	 'TECH_OPTICS', 'IMPROVEMENT_SP_FERRY', 400, 0, 'KB_Z', 96, 'ENTITY_EVENT_BUILD', 1, 1,
	 'SP_UNIT_ACTION_ATLAS', 0, 1, 1),
	('BUILD_SP_BRIDGE', 'TXT_KEY_BUILD_SP_BRIDGE', 'TXT_KEY_BUILD_SP_BRIDGE_HELP', 'TXT_KEY_BUILD_SP_BRIDGE_HELP',
	 'TECH_REPLACEABLE_PARTS', 'IMPROVEMENT_SP_BRIDGE', 800, 0, 'KB_X', 95, 'ENTITY_EVENT_BUILD', 1, 1,
	 'SP_UNIT_ACTION_ATLAS', 0, 1, 1);

INSERT INTO Unit_Builds (UnitType, BuildType)
SELECT Type, 'BUILD_SP_FERRY' FROM Units WHERE Class = 'UNITCLASS_WORKER'
UNION ALL
SELECT Type, 'BUILD_SP_BRIDGE' FROM Units WHERE Class = 'UNITCLASS_WORKER';
