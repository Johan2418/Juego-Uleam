extends RefCounted
## Static data of the TECNOLOGÍA mode (open house): boss order, names, accents, arena spots and facts.
## No class_name: preload("res://scripts/tech/tech_data.gd").

const ORDER := ["chatgpt", "claude", "gemini", "cursor", "supabase"]

const INFO := {
	"chatgpt": {
		"name": "CHATGPT",
		"accent": Color("10a37f"),
		"spot": "biblioteca",
		"facts": [
			"Lo creó OpenAI y salió en noviembre de 2022.",
			"GPT significa Generative Pre-trained Transformer.",
			"Llegó a unos 100 millones de usuarios en solo dos meses.",
		],
	},
	"claude": {
		"name": "CLAUDE",
		"accent": Color("d97757"),
		"spot": "plaza central al atardecer",
		"facts": [
			"Lo creó Anthropic, una empresa fundada en 2021.",
			"Se entrena con un método llamado Constitutional AI.",
			"Su nombre suele asociarse a Claude Shannon, padre de la teoría de la información.",
		],
	},
	"gemini": {
		"name": "GEMINI",
		"accent": Color("4285f4"),
		"spot": "cancha de noche con estrellas",
		"facts": [
			"Lo creó Google DeepMind y se presentó en diciembre de 2023.",
			"Es multimodal: entiende texto, imágenes, audio y video.",
			"Reemplazó a Bard como el asistente de Google.",
		],
	},
	"cursor": {
		"name": "CURSOR",
		"accent": Color("e0e0e0"),
		"spot": "aula de programación",
		"facts": [
			"Es un editor de código con IA creado por Anysphere.",
			"Está construido sobre VS Code.",
			"Su autocompletado 'Tab' intenta predecir tu siguiente edición.",
		],
	},
	"supabase": {
		"name": "SUPABASE",
		"accent": Color("3ecf8e"),
		"spot": "archivo/secretaría con estantes",
		"facts": [
			"Es una alternativa open source a Firebase.",
			"Está construido sobre PostgreSQL.",
			"Incluye autenticación, almacenamiento, realtime y edge functions.",
		],
	},
}

const LOGO_PATH := "res://assets/sprites/tech/logo_%s.png"
const HUB_ART := "res://assets/sprites/tech/hub.png"


static func boss_name(kind: String) -> String:
	return str(INFO.get(kind, {}).get("name", kind.to_upper()))


static func accent(kind: String) -> Color:
	return INFO.get(kind, {}).get("accent", Color.WHITE)


static func facts(kind: String) -> Array:
	return INFO.get(kind, {}).get("facts", [])


## Clean logo sprite (Task 1 art); null until it exists.
static func logo(kind: String) -> Texture2D:
	var p := LOGO_PATH % kind
	return load(p) if ResourceLoader.exists(p) else null
