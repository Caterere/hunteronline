class_name HatsuVfxConfig
extends Resource

## Configuração modular de VFX para Hatsus forjados (sem sprites manuais).
## `power_scale` tipicamente deriva de maestria + votos (1.0 … 2.5).

enum ShapeType {
	BEAM,
	BURST,
	AURA,
	ZONE,
	CONSTRUCT,
}

@export var shape_type: ShapeType = ShapeType.BURST
@export var primary_color: Color = Color(0.45, 0.85, 1.0, 1.0)
@export var secondary_color: Color = Color(0.85, 0.95, 1.0, 0.85)
@export_range(1.0, 2.5, 0.01) var power_scale: float = 1.0


## Monta power_scale a partir de maestria (0–100) e intensidade de votos (0–1).
static func power_from_mastery_and_vows(mastery: float, vow_intensity: float = 0.0) -> float:
	var m: float = clampf(mastery / 100.0, 0.0, 1.0)
	var v: float = clampf(vow_intensity, 0.0, 1.0)
	return clampf(1.0 + m * 1.0 + v * 0.5, 1.0, 2.5)


static func make(
	shape: ShapeType,
	primary: Color,
	secondary: Color = Color(1, 1, 1, 0.8),
	power: float = 1.0
) -> HatsuVfxConfig:
	var cfg := HatsuVfxConfig.new()
	cfg.shape_type = shape
	cfg.primary_color = primary
	cfg.secondary_color = secondary
	cfg.power_scale = clampf(power, 1.0, 2.5)
	return cfg
