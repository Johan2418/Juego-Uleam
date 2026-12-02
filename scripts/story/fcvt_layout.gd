extends RefCounted
## GENERADO por tools/build_map_fcvt.py desde tools/fcvt_layout.json (no editar a mano:
## cambiar tools/plano_fcvt.py y volver a correr los dos scripts). Unidades = tiles de 32 px.

const LAYOUT := {
	"size": [
		90,
		64
	],
	"tile_px": 32,
	"spawn": [
		35,
		4
	],
	"exit_to_coliseum": [
		34,
		0,
		4,
		2
	],
	"roads": [
		{
			"name": "Calle Universidad",
			"rect": [
				34,
				0,
				4,
				64
			]
		}
	],
	"sidewalks": [
		[
			33,
			0,
			1,
			64
		],
		[
			38,
			0,
			1,
			64
		]
	],
	"crosswalks": [
		[
			33,
			19,
			6,
			2
		],
		[
			33,
			47,
			6,
			2
		]
	],
	"buildings": [
		{
			"id": "cdm",
			"name": "Ciencias del Mar (B-10)",
			"rect": [
				5,
				3,
				22,
				9
			],
			"facade": 3,
			"accent": "lime",
			"doors": [
				{
					"x": 15,
					"to": "lab_bio",
					"label": "Lab. de Biología"
				}
			]
		},
		{
			"id": "agro",
			"name": "Agropecuaria (B-15)",
			"rect": [
				11,
				21,
				20,
				10
			],
			"facade": 4,
			"accent": "olive",
			"vcols": true,
			"doors": [
				{
					"x": 20,
					"to": "aula_agro",
					"label": "Aulas (cerrado)"
				}
			]
		},
		{
			"id": "cesecca",
			"name": "Lab. CESECCA",
			"rect": [
				5,
				42,
				13,
				7
			],
			"facade": 3,
			"accent": "olive",
			"doors": [
				{
					"x": 11,
					"to": "lab_alimentos",
					"label": "Lab. de alimentos"
				}
			]
		},
		{
			"id": "facci",
			"name": "FACCI (B-16)",
			"rect": [
				43,
				36,
				30,
				9
			],
			"facade": 3,
			"accent": "olive",
			"doors": [
				{
					"x": 50,
					"to": "lab_comp",
					"label": "Lab. de cómputo"
				},
				{
					"x": 65,
					"to": "auditorio",
					"label": "Auditorio"
				}
			]
		},
		{
			"id": "biblio",
			"name": "Biblioteca FACCI",
			"rect": [
				75,
				38,
				11,
				7
			],
			"facade": 3,
			"accent": "olive",
			"doors": [
				{
					"x": 80,
					"to": null,
					"label": "(decorado)"
				}
			]
		}
	],
	"greenhouse": {
		"name": "Invernadero",
		"rect": [
			2,
			21,
			7,
			7
		],
		"door_x": 5,
		"to": "invernadero"
	},
	"plazas": [
		{
			"name": "Plaza de las astas",
			"rect": [
				5,
				12,
				22,
				7
			]
		},
		{
			"name": "Plaza Agro",
			"rect": [
				11,
				33,
				21,
				4
			]
		},
		{
			"name": "Plaza FACCI",
			"rect": [
				39,
				45,
				49,
				8
			]
		},
		{
			"name": "Vereda",
			"rect": [
				2,
				49,
				31,
				2
			]
		}
	],
	"planters": [
		[
			12,
			31,
			7,
			2
		],
		[
			23,
			31,
			7,
			2
		]
	],
	"huerto": [
		2,
		29,
		7,
		8
	],
	"forest": {
		"name": "El Bosque",
		"rect": [
			39,
			2,
			28,
			32
		]
	},
	"clearing": [
		47,
		13,
		12,
		9
	],
	"trails": [
		[
			52,
			2,
			2,
			11
		],
		[
			52,
			22,
			2,
			13
		],
		[
			52,
			33,
			23,
			2
		],
		[
			73,
			33,
			2,
			12
		],
		[
			39,
			17,
			8,
			2
		],
		[
			59,
			17,
			8,
			2
		]
	],
	"parkings": [
		{
			"name": "Parqueadero FACCI",
			"rect": [
				68,
				4,
				19,
				28
			]
		},
		{
			"name": "Parqueadero CESECCA",
			"rect": [
				19,
				40,
				13,
				9
			]
		}
	],
	"kiosks": [
		{
			"name": "Comedor / Tasty",
			"rect": [
				4,
				53,
				9,
				5
			]
		}
	],
	"flags": [
		[
			11,
			15
		],
		[
			16,
			15
		],
		[
			21,
			15
		]
	],
	"benches": [
		[
			7,
			17
		],
		[
			24,
			17
		],
		[
			44,
			49
		],
		[
			58,
			49
		],
		[
			72,
			49
		],
		[
			27,
			35
		],
		[
			50,
			19
		]
	],
	"big_trees": [
		[
			6,
			13
		],
		[
			26,
			13
		],
		[
			42,
			47
		],
		[
			56,
			51
		],
		[
			84,
			48
		],
		[
			31,
			22
		],
		[
			10,
			38
		],
		[
			31,
			44
		],
		[
			2,
			40
		],
		[
			15,
			52
		],
		[
			28,
			53
		],
		[
			64,
			50
		]
	],
	"stadium": {
		"name": "Estadio (fuera del mapa)",
		"rect": [
			39,
			56,
			24,
			8
		]
	},
	"courts": {
		"name": "Canchas (fuera del mapa)",
		"rect": [
			66,
			56,
			21,
			8
		]
	},
	"zones": [
		{
			"id": "z_bosque",
			"name": "1 · El Bosque",
			"rect": [
				39,
				2,
				28,
				32
			],
			"kind": "exterior"
		},
		{
			"id": "z_astas",
			"name": "2 · Plaza de las astas",
			"rect": [
				3,
				12,
				26,
				8
			],
			"kind": "exterior"
		},
		{
			"id": "z_parq",
			"name": "3 · Parqueaderos",
			"rect": [
				68,
				4,
				19,
				28
			],
			"kind": "exterior"
		},
		{
			"id": "z_facci",
			"name": "4 · Plaza FACCI",
			"rect": [
				39,
				45,
				49,
				8
			],
			"kind": "exterior"
		},
		{
			"id": "z_huerto",
			"name": "5 · Huerto",
			"rect": [
				2,
				28,
				8,
				9
			],
			"kind": "exterior"
		}
	],
	"interiors": [
		{
			"id": "lab_comp",
			"name": "Lab. de cómputo",
			"from": "facci"
		},
		{
			"id": "auditorio",
			"name": "Auditorio FACCI",
			"from": "facci"
		},
		{
			"id": "invernadero",
			"name": "Invernadero",
			"from": "greenhouse"
		},
		{
			"id": "lab_bio",
			"name": "Lab. de biología marina (peceras)",
			"from": "cdm"
		}
	]
}
