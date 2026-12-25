class_name Materials
extends RefCounted
## Все поверхности игры. Цвета заданы как на экране при дневном свете, шейдер один.

const SURF: String = "res://assets/textures/surf/"
const DEFS: Dictionary = {
	"stone": {"care_k": 0.6, "t": "sandstone_cracks", "tint": "#7a756b", "sat": 0.22, "detail": 1.35, "scale": 0.55, "rust": 0.0, "leak_k": 1.25, "rough": 0.92, "tone_k": 0.34, "porous": 0.42, "bump": 1.25, "cylinder": 1.0, "moss": 0.35, "mask_scale": 0.21},
	"mortar": {"care_k": 0.6, "t": "rough_concrete", "tint": "#67625a", "sat": 0.1, "scale": 0.6, "rust": 0.0, "leak_k": 0.9, "rough": 0.97, "cylinder": 1.0, "moss": 1.0, "leak_up": 0.05},
	"concrete": {"care_k": 0.6, "t": "rough_concrete", "tint": "#64605a", "sat": 0.1, "detail": 0.9, "scale": 0.28, "rust": 0.0, "leak_k": 1.0, "rough": 0.9, "porous": 0.55, "cylinder": 1.0, "puddle": 0.9, "moss": 0.3, "mask_scale": 0.13, "bump": 1.2},
	"flag": {"t": "sandstone_cracks", "tint": "#77716a", "sat": 0.15, "scale": 0.42, "rust": 0.0, "rough": 0.8, "tone_k": 0.4, "porous": 0.68, "puddle": 1.0, "moss": 0.25, "bump": 0.9, "wet_k": 1.6, "mask_scale": 0.5},
	"rust": {"care_k": 0.24, "t": "rusty_metal_04", "t2": "rust_coarse_01", "tint": "#5a4337", "tint2": "#5c3524", "sat": 0.8, "scale": 0.45, "scale2": 0.7, "rust": 0.52, "rough": 0.72, "rough2": 0.88, "spec": 0.4, "tone_k": 0.35, "leak_k": 0.7, "porous": 0.35, "mask_scale": 0.4, "edge_k": 0.2},
	"leg": {"care_k": 0.17, "t": "rusty_painted_metal", "t2": "rusty_metal_04", "tint": "#958b7a", "tint2": "#673a27", "sat": 0.5, "scale": 0.22, "scale2": 0.3, "rust": 0.60, "rust_soft": 0.13, "leak_rust": 0.5, "leak_k": 0.9, "rough": 0.62, "rough2": 0.86, "spec": 0.45, "tide": 1.0, "tone_k": 0.1, "mask_scale": 0.16, "porous": 0.35},
	"iron": {"care_k": 0.24, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#403e3c", "tint2": "#563726", "sat": 0.4, "scale": 0.8, "scale2": 1.1, "rust": 0.46, "rough": 0.5, "rough2": 0.85, "metal": 0.35, "tone_k": 0.25, "mask_scale": 0.8},
	"blackpaint": {"care_k": 0.2, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#272726", "tint2": "#5a3a27", "sat": 0.2, "detail": 0.5, "scale": 1.1, "scale2": 1.6, "rust": 0.37, "rust_soft": 0.035, "edge_k": 0.28, "primer_k": 0.95, "primer": "#8d9384", "rough": 0.34, "rough2": 0.86, "tone_k": 0.2, "mask_scale": 0.95, "bump": 0.5, "wet_k": 1.3},
	"copper": {"care_k": 0.15, "t": "green_metal_rust", "t2": "rusty_metal_04", "tint": "#6f8078", "tint2": "#5d4a36", "sat": 0.25, "scale": 0.35, "rust": 0.36, "leak_k": 0.4, "rough": 0.6, "metal": 0.15, "tone_k": 0.2, "mask_scale": 0.4, "edge_k": 0.1},
	"brass": {"care_k": 0.28, "t": "metal_plate_02", "t2": "green_metal_rust", "tint": "#97805a", "tint2": "#4a4433", "sat": 0.15, "detail": 0.8, "scale": 1.6, "scale2": 1.2, "rust": 0.45, "rust_soft": 0.14, "edge_k": -0.35, "rough": 0.34, "rough2": 0.7, "metal": 0.92, "metal2": 0.3, "tone_k": 0.1, "mask_scale": 1.6, "bump": 0.4, "spec": 0.5},
	"steel": {"care_k": 0.18, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#85878a", "tint2": "#5b3a2a", "sat": 0.1, "detail": 0.7, "scale": 1.8, "rust": 0.30, "rough": 0.36, "metal": 0.85, "metal2": 0.1, "mask_scale": 1.5, "edge_k": -0.1, "bump": 0.4},
	"grate": {"care_k": 0.24, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#6d7072", "tint2": "#6a3c26", "sat": 0.2, "scale": 0.8, "rust": 0.42, "rough": 0.45, "metal": 0.45, "mask_scale": 0.5, "wet_k": 1.8},
	"planks": {"t": "weathered_planks", "tint": "#6b6258", "sat": 0.4, "scale": 0.5, "rust": 0.0, "rough": 0.85, "tone_k": 0.3, "porous": 0.5},
	"pile": {"t": "rough_wood", "tint": "#5b5248", "sat": 0.3, "scale": 0.6, "rust": 0.0, "rough": 0.9, "tide": 1.0, "porous": 0.5, "tone_k": 0.3},
	"barnacle": {"t": "rough_concrete", "tint": "#8b877b", "sat": 0.2, "scale": 2.0, "rust": 0.0, "rough": 0.85, "tone_k": 0.55, "tide": 0.45, "wet_k": 1.0},
	"innerplaster": {"care_k": 0.12, "t": "worn_plaster_wall", "t2": "rough_concrete", "tint": "#8f877a", "tint2": "#5f574c", "sat": 0.35, "scale": 0.32, "scale2": 0.6, "rust": 0.44, "rough": 0.95, "wet_k": 0.12, "mask_scale": 0.22, "moss": 0.2},
	"innerpaint": {"care_k": 0.16, "t": "green_metal_rust", "t2": "rusty_metal_04", "tint": "#5c6660", "sat": 0.25, "scale": 0.4, "rust": 0.42, "rough": 0.7, "wet_k": 0.1, "primer_k": 0.4},
	"drumrust": {"care_k": 0.22, "t": "metal_plate_02", "t2": "rusty_metal_04", "tint": "#2c2a29", "tint2": "#523425", "sat": 0.4, "scale": 1.4, "scale2": 1.5, "rust": 0.48, "rust_soft": 0.08, "edge_k": 0.2, "primer_k": 0.35, "rough": 0.42, "rough2": 0.8, "metal": 0.2, "tone_k": 0.15, "mask_scale": 1.2, "bump": 0.6, "wet_k": 1.2},
	"patina": {"care_k": 0.17, "t": "green_metal_rust", "t2": "rust_coarse_01", "tint": "#7f9a8b", "tint2": "#5e3a28", "sat": 0.3, "scale": 1.6, "scale2": 1.6, "rust": 0.47, "rust_soft": 0.12, "edge_k": 0.25, "rough": 0.6, "metal": 0.2, "mask_scale": 1.9},
	"ropewire": {"care_k": 0.2, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#77736c", "tint2": "#4e3a2c", "sat": 0.2, "scale": 3.0, "scale2": 3.0, "rust": 0.42, "rough": 0.42, "metal": 0.6, "mask_scale": 1.4, "bump": 0.5},
	"roomstone": {"t": "sandstone_cracks", "t2": "worn_plaster_wall", "tint": "#645d52", "tint2": "#857a67", "scale2": 0.5, "sat": 0.25, "detail": 1.3, "scale": 0.7, "rust": 0.36, "rust_soft": 0.05, "edge_k": -0.35, "rough2": 0.97, "rough": 0.9, "tone_k": 0.4, "bump": 1.7, "moss": 0.25, "wet_k": 0.25, "porous": 0.35, "mask_scale": 0.4},
	"roommortar": {"t": "rough_concrete", "tint": "#3d3831", "sat": 0.1, "scale": 0.6, "rust": 0.0, "rough": 0.97, "wet_k": 0.1},
	"roomflag": {"t": "sandstone_cracks", "tint": "#5d574e", "sat": 0.12, "scale": 0.5, "rust": 0.0, "rough": 0.62, "tone_k": 0.4, "bump": 0.9, "puddle": 0.55, "damp": 1.0, "wet_k": 0.8, "porous": 0.35, "mask_scale": 0.35},
	"wainscot": {"t": "weathered_planks", "t2": "weathered_planks", "tint": "#b9beb3", "tint2": "#7a7264", "sat": 0.1, "detail": 0.35, "scale": 0.7, "scale2": 0.7, "rust": 0.27, "rust_soft": 0.03, "edge_k": 0.18, "rough": 0.62, "rough2": 0.9, "tone_k": 0.16, "mask_scale": 0.75, "bump": 0.5, "wet_k": 0.1},
	"casepaint": {"care_k": 0.12, "t": "metal_plate_02", "t2": "rusty_metal_04", "tint": "#8f9a92", "tint2": "#6f4631", "sat": 0.1, "detail": 0.5, "scale": 0.9, "scale2": 1.0, "rust": 0.23, "rust_soft": 0.05, "edge_k": 0.42, "rough": 0.55, "rough2": 0.85, "tone_k": 0.15, "mask_scale": 0.9, "bump": 0.6, "wet_k": 0.1},
	"casefloor": {"t": "metal_plate_02", "tint": "#5f5848", "sat": 0.3, "scale": 1.0, "rust": 0.25, "rough": 0.5, "metal": 0.2, "wet_k": 0.0},
	"caseback": {"t": "metal_plate_02", "tint": "#544c34", "sat": 0.3, "scale": 0.8, "rust": 0.10, "rough": 0.6, "wet_k": 0.0},
	"gpudark": {"t": "metal_plate_02", "tint": "#4b4a47", "sat": 0.1, "detail": 0.8, "scale": 2.2, "rust": 0.0, "rough": 0.45, "metal": 0.35, "tone_k": 0.25, "bump": 0.5, "wet_k": 0.0, "mask_scale": 1.5},
	"gpufin": {"t": "metal_plate_02", "tint": "#47443e", "sat": 0.1, "detail": 0.4, "scale": 2.0, "rust": 0.0, "rough": 0.5, "metal": 0.35, "tone_k": 0.25, "bump": 0.1, "wet_k": 0.0},
	"copperpipe": {"t": "metal_plate_02", "tint": "#bb9468", "sat": 0.1, "detail": 0.5, "scale": 2.0, "rust": 0.22, "rough": 0.40, "metal": 0.55, "wet_k": 0.0, "mask_scale": 2.0, "bump": 0.3},
	"goldpins": {"t": "metal_plate_02", "tint": "#c9a45c", "sat": 0.0, "detail": 0.3, "scale": 3.0, "rust": 0.0, "rough": 0.3, "metal": 0.95, "wet_k": 0.0, "bump": 0.1},
	"pcb": {"t": "metal_plate_02", "tint": "#262b27", "sat": 0.0, "detail": 0.3, "scale": 2.0, "rust": 0.0, "rough": 0.5, "wet_k": 0.0, "bump": 0.1},
	"fanblade": {"t": "metal_plate_02", "tint": "#29292b", "sat": 0.0, "detail": 0.4, "scale": 2.0, "rust": 0.0, "rough": 0.42, "wet_k": 0.0, "bump": 0.15},
	"engrave": {"t": "metal_plate_02", "tint": "#1c1712", "sat": 0.0, "detail": 0.0, "scale": 2.0, "rust": 0.0, "rough": 0.7, "wet_k": 0.0, "bump": 0.0},
	"cork": {"t": "rough_concrete", "t2": "worn_plaster_wall", "tint": "#94734a", "tint2": "#6e5334", "sat": 0.0, "detail": 1.0, "scale": 0.45, "scale2": 1.1, "rust": 0.0, "rough": 0.96, "wet_k": 0.0, "mask_scale": 7.0, "bump": 0.5},
	"buttonred": {"t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#8f2a22", "tint2": "#4b4038", "sat": 0.0, "detail": 0.3, "scale": 2.0, "rust": 0.16, "rust_soft": 0.03, "rough": 0.38, "wet_k": 0.0, "mask_scale": 6.0, "bump": 0.1},
	"dialface": {"t": "worn_plaster_wall", "tint": "#c4bda8", "sat": 0.4, "detail": 0.5, "scale": 1.0, "rust": 0.0, "rough": 0.5, "wet_k": 0.0, "bump": 0.1},
	"limewash": {"t": "worn_plaster_wall", "t2": "rough_concrete", "tint": "#b4b1a7", "tint2": "#6a5f50", "sat": 0.25, "scale": 0.7, "scale2": 0.9, "rust": 0.27, "rust_soft": 0.06, "rough": 0.95, "wet_k": 0.1, "mask_scale": 0.9},
	"bronze": {"t": "metal_plate_02", "t2": "green_metal_rust", "tint": "#7d6440", "tint2": "#4a4a3a", "sat": 0.2, "detail": 0.8, "scale": 1.5, "rust": 0.38, "rust_soft": 0.14, "edge_k": -0.3, "rough": 0.40, "metal": 0.85, "metal2": 0.3, "wet_k": 0.1, "mask_scale": 1.5, "bump": 0.5},
	"bench": {"t": "rough_wood", "tint": "#4a3626", "sat": 0.4, "detail": 1.25, "scale": 1.1, "rust": 0.0, "rough": 0.52, "tone_k": 0.25, "wet_k": 0.1, "bump": 1.5},
	"mattress": {"t": "rough_linen", "t2": "rough_linen", "tint": "#8f8674", "tint2": "#7d7362", "sat": 0.0, "detail": 4.0, "scale": 1.9, "scale2": 1.7, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 3.0, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"pillow": {"t": "rough_linen", "t2": "rough_linen", "tint": "#a59c8a", "tint2": "#978d79", "sat": 0.0, "detail": 4.0, "scale": 2.4, "scale2": 1.7, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 2.2, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"blanket": {"t": "rough_linen", "t2": "rough_linen", "tint": "#343d3a", "tint2": "#2a312f", "sat": 0.0, "detail": 4.0, "scale": 1.5, "scale2": 1.3, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 4.0, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"enamel": {"t": "worn_plaster_wall", "t2": "rust_coarse_01", "tint": "#c9c7bf", "tint2": "#33302c", "sat": 0.0, "detail": 0.2, "scale": 2.0, "rust": 0.20, "rust_soft": 0.02, "rough": 0.25, "wet_k": 0.0, "mask_scale": 4.0, "bump": 0.1},
	"leather": {"t": "brown_leather", "tint": "#5b3b27", "sat": 0.4, "scale": 2.0, "rust": 0.0, "rough": 0.6, "wet_k": 0.0},
	"rubber": {"t": "metal_plate_02", "tint": "#262625", "sat": 0.0, "detail": 0.3, "scale": 1.0, "rust": 0.0, "rough": 0.6, "bump": 0.2},
	"netting": {"t": "rough_wood", "tint": "#46524a", "sat": 0.2, "scale": 2.5, "rust": 0.0, "rough": 0.95, "wet_k": 0.7},
	"floatred": {"t": "metal_plate_02", "t2": "worn_plaster_wall", "tint": "#8c3a2c", "tint2": "#b0a898", "sat": 0.1, "detail": 0.4, "scale": 3.0, "rust": 0.32, "rust_soft": 0.05, "rough": 0.5, "wet_k": 0.8, "mask_scale": 5.0, "bump": 0.3},
	"hullpaint": {"care_k": 0.2, "t": "worn_plaster_wall", "t2": "weathered_planks", "tint": "#a9a598", "tint2": "#5e554a", "sat": 0.1, "detail": 0.5, "scale": 1.0, "scale2": 0.9, "rust": 0.40, "rust_soft": 0.04, "edge_k": 0.3, "rough": 0.6, "rough2": 0.9, "tone_k": 0.2, "mask_scale": 1.1, "bump": 0.6},
	"bone": {"t": "worn_plaster_wall", "tint": "#a79d84", "sat": 0.3, "detail": 0.9, "scale": 2.2, "rust": 0.0, "rough": 0.55, "tone_k": 0.2, "bump": 0.9, "wet_k": 0.8},
	"paper": {"t": "worn_plaster_wall", "t2": "worn_plaster_wall", "tint": "#b8ad92", "tint2": "#7d6b4e", "sat": 0.2, "detail": 0.35, "scale": 1.6, "scale2": 2.0, "rust": 0.32, "rust_soft": 0.12, "rough": 0.95, "wet_k": 0.2, "mask_scale": 2.6, "bump": 0.3},
	"canvas": {"t": "brown_leather", "tint": "#8b8270", "sat": 0.1, "detail": 0.4, "scale": 3.0, "rust": 0.0, "rough": 0.97, "wet_k": 0.5, "bump": 0.6},
	"rope": {"t": "rough_wood", "tint": "#8d7a5c", "sat": 0.3, "scale": 2.5, "rust": 0.0, "rough": 0.95, "wet_k": 0.5},
	# Отделка за монеты
	"brick_old": {"care_k": 0.6, "t": "medieval_red_brick", "tint": "#7d5546", "sat": 0.62, "detail": 1.15, "scale": 0.44, "wrap": 8.0, "rust": 0.0, "leak_k": 1.0, "rough": 0.92, "tone_k": 0.1, "porous": 0.45, "bump": 1.5, "cylinder": 1.0, "moss": 0.35, "mask_scale": 0.21},
	"brick_dark": {"care_k": 0.6, "t": "medieval_red_brick", "tint": "#4d4540", "sat": 0.28, "detail": 1.3, "scale": 0.44, "wrap": 8.0, "rust": 0.0, "leak_k": 1.0, "rough": 0.86, "tone_k": 0.1, "porous": 0.4, "bump": 1.5, "cylinder": 1.0, "moss": 0.3, "mask_scale": 0.21},
	"shingle": {"care_k": 0.6, "t": "roof_slates_02", "tint": "#77736a", "sat": 0.45, "detail": 1.25, "scale": 0.33, "wrap": 6.0, "rust": 0.0, "leak_k": 0.9, "rough": 0.9, "tone_k": 0.1, "porous": 0.5, "bump": 1.6, "cylinder": 1.0, "moss": 0.5, "mask_scale": 0.21},
	"sheet_copper": {"care_k": 0.2, "t": "green_metal_rust", "t2": "rusty_metal_04", "tint": "#61796e", "tint2": "#5c4433", "sat": 0.15, "detail": 1.1, "scale": 0.4, "scale2": 0.5, "rust": 0.40, "rust_soft": 0.12, "edge_k": 0.2, "leak_k": 0.35, "rough": 0.62, "metal": 0.15, "tone_k": 0.35, "cylinder": 1.0, "mask_scale": 0.4},
	"sheet_brown": {"care_k": 0.2, "t": "metal_plate_02", "t2": "green_metal_rust", "tint": "#6a4430", "tint2": "#64786c", "sat": 0.3, "detail": 0.8, "scale": 0.5, "scale2": 0.6, "rust": 0.37, "rust_soft": 0.13, "edge_k": 0.12, "leak_k": 0.3, "rough": 0.45, "metal": 0.55, "tone_k": 0.5, "cylinder": 1.0, "mask_scale": 0.4},
	"boards_tar": {"care_k": 0.6, "t": "rough_wood", "tint": "#2b2724", "sat": 0.3, "detail": 1.2, "scale": 0.8, "rust": 0.0, "leak_k": 0.8, "rough": 0.72, "tone_k": 0.55, "porous": 0.3, "bump": 1.4, "cylinder": 1.0, "mask_scale": 0.3},
	"boards_grey": {"care_k": 0.6, "t": "rough_wood", "tint": "#77726a", "sat": 0.4, "detail": 1.3, "scale": 0.8, "rust": 0.0, "leak_k": 0.9, "rough": 0.9, "tone_k": 0.5, "porous": 0.5, "bump": 1.4, "cylinder": 1.0, "moss": 0.25, "mask_scale": 0.3},
	"hoop": {"care_k": 0.24, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#353332", "tint2": "#5a3726", "sat": 0.3, "scale": 0.9, "scale2": 1.1, "rust": 0.55, "rough": 0.55, "rough2": 0.88, "metal": 0.25, "tone_k": 0.2, "mask_scale": 0.8},
	# Металл
	"blued": {"care_k": 0.15, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#2b2f38", "tint2": "#4a372b", "sat": 0.05, "detail": 0.55, "scale": 1.3, "scale2": 1.6, "rust": 0.26, "rust_soft": 0.06, "edge_k": 0.12, "rough": 0.34, "rough2": 0.8, "metal": 0.75, "tone_k": 0.2, "mask_scale": 1.2, "bump": 0.4},
	"wornsteel": {"care_k": 0.15, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#8a8b8b", "tint2": "#4d443d", "sat": 0.1, "detail": 0.9, "scale": 1.5, "scale2": 1.6, "rust": 0.36, "rust_soft": 0.14, "edge_k": -0.3, "rough": 0.40, "rough2": 0.75, "metal": 0.8, "metal2": 0.3, "tone_k": 0.25, "mask_scale": 1.3, "bump": 0.6},
	"nickel": {"care_k": 0.1, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#b3b0a6", "tint2": "#5a5248", "sat": 0.05, "detail": 0.4, "scale": 1.8, "rust": 0.24, "rust_soft": 0.12, "edge_k": -0.3, "rough": 0.24, "rough2": 0.6, "metal": 0.9, "metal2": 0.5, "mask_scale": 1.4, "bump": 0.25},
	"zinc": {"care_k": 0.15, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#8f9698", "tint2": "#6d6256", "sat": 0.05, "detail": 0.8, "scale": 1.0, "scale2": 1.2, "rust": 0.28, "rust_soft": 0.12, "edge_k": 0.1, "leak_k": 0.3, "rough": 0.5, "metal": 0.5, "tone_k": 0.3, "mask_scale": 0.7, "bump": 0.4},
	"lead": {"care_k": 0.15, "t": "worn_plaster_wall", "t2": "metal_plate_02", "tint": "#666b70", "tint2": "#8b8f90", "sat": 0.0, "detail": 0.6, "scale": 0.5, "scale2": 0.6, "rust": 0.34, "rust_soft": 0.14, "leak_k": 0.35, "rough": 0.68, "rough2": 0.6, "metal": 0.25, "metal2": 0.3, "tone_k": 0.25, "mask_scale": 0.45, "bump": 0.4},
	"finebrass": {"care_k": 0.2, "t": "metal_plate_02", "t2": "green_metal_rust", "tint": "#9c7648", "tint2": "#4a3e2a", "sat": 0.0, "detail": 0.7, "scale": 1.6, "scale2": 1.2, "rust": 0.36, "rust_soft": 0.14, "edge_k": -0.35, "rough": 0.36, "rough2": 0.68, "metal": 0.8, "metal2": 0.35, "mask_scale": 1.2, "bump": 0.35},
	"finebronze": {"care_k": 0.2, "t": "metal_plate_02", "t2": "green_metal_rust", "tint": "#6b4d2f", "tint2": "#3b3a2e", "sat": 0.05, "detail": 0.8, "scale": 1.4, "scale2": 1.1, "rust": 0.38, "rust_soft": 0.14, "edge_k": -0.3, "leak_k": 0.3, "rough": 0.44, "rough2": 0.7, "metal": 0.75, "metal2": 0.3, "mask_scale": 0.9, "bump": 0.4},
	"finecopper": {"care_k": 0.2, "t": "metal_plate_02", "t2": "green_metal_rust", "tint": "#804c34", "tint2": "#4c5a50", "sat": 0.25, "detail": 0.8, "scale": 1.2, "scale2": 1.0, "rust": 0.38, "rust_soft": 0.13, "edge_k": -0.2, "leak_k": 0.25, "rough": 0.44, "rough2": 0.7, "metal": 0.75, "metal2": 0.2, "tone_k": 0.25, "mask_scale": 0.8, "bump": 0.4},
	"stoveiron": {"care_k": 0.15, "t": "metal_plate_02", "t2": "rust_coarse_01", "tint": "#262524", "tint2": "#4f3527", "sat": 0.1, "detail": 0.8, "scale": 1.4, "scale2": 1.5, "rust": 0.27, "rust_soft": 0.10, "rough": 0.60, "rough2": 0.88, "metal": 0.3, "mask_scale": 1.1, "bump": 0.8},
	# Дерево: шпон с волокном вдоль бруса, доски с волокном вверх
	"oak": {"t": "walnut_veneer_02", "tint": "#83643f", "sat": 0.25, "detail": 1.0, "scale": 1.3, "rust": 0.0, "rough": 0.6, "tone_k": 0.25, "wet_k": 0.5, "bump": 1.0},
	"walnut": {"t": "walnut_veneer_02", "tint": "#543727", "sat": 0.3, "detail": 1.25, "scale": 1.3, "rust": 0.0, "rough": 0.5, "tone_k": 0.25, "wet_k": 0.5, "bump": 1.0},
	"blackoak": {"t": "walnut_veneer_02", "tint": "#2d2622", "sat": 0.2, "detail": 1.2, "scale": 1.3, "rust": 0.0, "rough": 0.55, "tone_k": 0.3, "wet_k": 0.5, "bump": 1.0},
	"ash": {"t": "walnut_veneer_02", "tint": "#a1885f", "sat": 0.15, "detail": 0.9, "scale": 1.3, "rust": 0.0, "rough": 0.58, "tone_k": 0.2, "wet_k": 0.5, "bump": 1.0},
	"cherry": {"t": "walnut_veneer_02", "tint": "#5a3325", "sat": 0.3, "detail": 1.0, "scale": 1.3, "rust": 0.0, "rough": 0.45, "tone_k": 0.2, "wet_k": 0.5, "bump": 1.0},
	"panel_oak": {"t": "rough_wood", "tint": "#7d6040", "sat": 0.3, "detail": 0.85, "scale": 1.0, "rust": 0.0, "rough": 0.68, "tone_k": 0.35, "wet_k": 0.6, "bump": 1.1},
	"panel_walnut": {"t": "rough_wood", "tint": "#50372a", "sat": 0.3, "detail": 0.9, "scale": 1.0, "rust": 0.0, "rough": 0.6, "tone_k": 0.35, "wet_k": 0.6, "bump": 1.1},
	"panel_black": {"t": "rough_wood", "tint": "#2c2724", "sat": 0.2, "detail": 0.9, "scale": 1.0, "rust": 0.0, "rough": 0.62, "tone_k": 0.4, "wet_k": 0.6, "bump": 1.1},
	"floorpine": {"t": "rough_wood", "tint": "#8f7c60", "sat": 0.25, "detail": 0.8, "scale": 0.8, "rust": 0.0, "rough": 0.75, "tone_k": 0.35, "bump": 0.9, "mask_scale": 0.4},
	"flooroak": {"t": "rough_wood", "tint": "#6c4f33", "sat": 0.3, "detail": 0.85, "scale": 0.8, "rust": 0.0, "rough": 0.58, "tone_k": 0.4, "bump": 0.9, "mask_scale": 0.4},
	"floordark": {"t": "rough_wood", "tint": "#3a2d25", "sat": 0.3, "detail": 0.9, "scale": 0.8, "rust": 0.0, "rough": 0.52, "tone_k": 0.45, "bump": 0.9, "mask_scale": 0.4},
	# Ткань и эмаль, без узоров
	"linen": {"t": "rough_linen", "t2": "rough_linen", "tint": "#978b73", "tint2": "#857a63", "sat": 0.0, "detail": 4.0, "scale": 2.2, "scale2": 1.7, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 3.0, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"jute": {"t": "rough_linen", "t2": "rough_linen", "tint": "#766a50", "tint2": "#5f5139", "sat": 0.0, "detail": 5.0, "scale": 1.5, "scale2": 1.7, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 4.0, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"woolgrey": {"t": "rough_linen", "t2": "rough_linen", "tint": "#565654", "tint2": "#474643", "sat": 0.0, "detail": 4.0, "scale": 2.2, "scale2": 1.7, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 3.0, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"woolred": {"t": "rough_linen", "t2": "rough_linen", "tint": "#4a2520", "tint2": "#3a1e1a", "sat": 0.0, "detail": 4.0, "scale": 2.2, "scale2": 1.7, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 3.0, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"woolblue": {"t": "rough_linen", "t2": "rough_linen", "tint": "#28323d", "tint2": "#212a34", "sat": 0.0, "detail": 4.0, "scale": 2.2, "scale2": 1.7, "rust": 0.36, "rust_soft": 0.20, "edge_k": 0.1, "rough": 1.0, "rough2": 1.0, "wet_k": 0.0, "mask_scale": 1.6, "bump": 3.0, "bump2": 2.5, "spec": 0.12, "tone_k": 0.3},
	"enamelwhite": {"t": "worn_plaster_wall", "t2": "rust_coarse_01", "tint": "#d2cec2", "tint2": "#33302c", "sat": 0.0, "detail": 0.2, "scale": 2.0, "rust": 0.17, "rust_soft": 0.02, "rough": 0.22, "wet_k": 0.0, "mask_scale": 4.0, "bump": 0.1},
	"enamelgreen": {"t": "worn_plaster_wall", "t2": "rust_coarse_01", "tint": "#2c4438", "tint2": "#2a2623", "sat": 0.0, "detail": 0.3, "scale": 2.0, "rust": 0.20, "rust_soft": 0.02, "rough": 0.24, "wet_k": 0.0, "mask_scale": 4.0, "bump": 0.1},
	"enamelblue": {"t": "worn_plaster_wall", "t2": "rust_coarse_01", "tint": "#2b3c50", "tint2": "#26221f", "sat": 0.0, "detail": 0.3, "scale": 2.0, "rust": 0.21, "rust_soft": 0.02, "rough": 0.24, "wet_k": 0.0, "mask_scale": 5.0, "bump": 0.1},
}

static var _cache: Dictionary = {}
static var _means: Dictionary = {}


static func _lin(hex: String) -> Vector3:
	var c: Color = Color(hex).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)


## id материала; local: рисунок привязан к предмету, а не к миру (для подвижных деталей).
static func get_mat(id: String, local: bool = false) -> Material:
	var key: String = id + ("_l" if local else "")
	if _cache.has(key):
		return _cache[key]
	var m: Material = _special(id)
	if m == null:
		m = _surface(id, local)
	_cache[key] = m
	return m


static func _surface(id: String, local: bool) -> ShaderMaterial:
	if _means.is_empty():
		_means = Data.read_json("res://data/surfaces.json")
	# После двоеточия: z волокно вдоль оси z, i стоит в комнате и не мокнет.
	var how: String = id.get_slice(":", 1) if id.contains(":") else ""
	id = id.get_slice(":", 0)
	if not DEFS.has(id):
		push_error("Нет материала " + id)
		id = "iron"
	var d: Dictionary = DEFS[id]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://shaders/surface.gdshader")
	var t: String = d["t"]
	var t2: String = d.get("t2", "rust_coarse_01")
	m.set_shader_parameter("alb", load(SURF + t + "_d.jpg"))
	m.set_shader_parameter("nor", load(SURF + t + "_n.jpg"))
	m.set_shader_parameter("arm", load(SURF + t + "_r.jpg"))
	m.set_shader_parameter("alb2", load(SURF + t2 + "_d.jpg"))
	m.set_shader_parameter("nor2", load(SURF + t2 + "_n.jpg"))
	m.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
	m.set_shader_parameter("streaks", load("res://assets/textures/gen/streaks.png"))
	m.set_shader_parameter("mean1", Vector3(_means[t][0], _means[t][1], _means[t][2]))
	m.set_shader_parameter("mean2", Vector3(_means[t2][0], _means[t2][1], _means[t2][2]))
	m.set_shader_parameter("local_space", 1.0 if local else 0.0)
	for k: String in d:
		if k == "t" or k == "t2":
			continue
		var v: Variant = d[k]
		m.set_shader_parameter(k, _lin(v) if v is String else v)
	if how.contains("z"):
		m.set_shader_parameter("turn", 1.0)
	if how.contains("i"):
		for k: String in ["wet_k", "leak_k", "moss", "puddle"]:
			m.set_shader_parameter(k, 0.0)
	return m


static func _special(id: String) -> Material:
	match id:
		"bottle":
			var v: StandardMaterial3D = StandardMaterial3D.new()
			v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			v.albedo_color = Color(0.10, 0.17, 0.12, 0.62)
			v.roughness = 0.12
			v.metallic_specular = 0.7
			return v
		"lensglass", "bulbglass":
			var l: ShaderMaterial = ShaderMaterial.new()
			l.shader = load("res://shaders/lens.gdshader")
			l.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
			l.set_shader_parameter("bulb", 1.0 if id == "bulbglass" else 0.0)
			l.render_priority = 1 if id == "lensglass" else 0
			return l
		"foggyglass", "caseglass", "glass":
			var f: ShaderMaterial = ShaderMaterial.new()
			f.shader = load("res://shaders/pane.gdshader")
			f.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
			f.set_shader_parameter("streaks", load("res://assets/textures/gen/streaks.png"))
			f.set_shader_parameter("haze", {"foggyglass": 0.42, "glass": 0.07}.get(id, 0.015))
			f.set_shader_parameter("scratch", {"foggyglass": 0.0, "glass": 0.42}.get(id, 0.14))
			f.render_priority = 1
			return f
		"searchglass", "nightbulb":
			# Горят только ночью: яркость общая на все такие лампы.
			var nb: StandardMaterial3D = StandardMaterial3D.new()
			nb.albedo_color = Color(0.45, 0.43, 0.38)
			nb.roughness = 0.25
			nb.emission_enabled = true
			nb.emission = Color("#ffd49a")
			nb.emission_energy_multiplier = 0.0
			return nb
		"forgecoal":
			var fc: StandardMaterial3D = StandardMaterial3D.new()
			fc.albedo_color = Color(0.12, 0.05, 0.03)
			fc.emission_enabled = true
			fc.emission = Color("#ff6a24")
			fc.emission_energy_multiplier = 2.6
			return fc
		"radarglass":
			# Тёмное выпуклое стекло: погасший экран, иллюминатор.
			var dg: StandardMaterial3D = StandardMaterial3D.new()
			dg.albedo_color = Color(0.030, 0.036, 0.036)
			dg.roughness = 0.10
			dg.metallic_specular = 0.75
			return dg
		"radarscreen":
			var rs: ShaderMaterial = ShaderMaterial.new()
			rs.shader = load("res://shaders/radar.gdshader")
			return rs
		"fishskin":
			var fs: ShaderMaterial = ShaderMaterial.new()
			fs.shader = load("res://shaders/fish.gdshader")
			fs.set_shader_parameter("noise", load("res://assets/textures/gen/noise.png"))
			return fs
		"casebulb", "lampbulb":
			var cb: StandardMaterial3D = StandardMaterial3D.new()
			cb.albedo_color = Color(0.4, 0.3, 0.2)
			cb.emission_enabled = true
			cb.emission = Color("#ffc98a")
			cb.emission_energy_multiplier = 14.0
			return cb
		"bulb":
			var b: StandardMaterial3D = StandardMaterial3D.new()
			b.albedo_color = Color(0.5, 0.45, 0.35)
			b.emission_enabled = true
			b.emission = Color("#ffd9a0")
			b.emission_energy_multiplier = 0.0
			return b
	if id.begins_with("x_"):
		return load("res://docs/secret/src/look.gd").make(id)
	return null


## Материалы для находок: растворяются в тумане, намокают, стареют.
static func dress_item(root: Node, wear: float) -> void:
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for i: int in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, item_mat(src.resource_name if src else "iron", wear))


static func item_mat(id: String, wear: float) -> Material:
	var step: float = snappedf(wear, 0.25)
	var key: String = "%s_i%.2f" % [id, step]
	if _cache.has(key):
		return _cache[key]
	var m: Material = _special(id)
	if m == null:
		m = _surface(id, true)
		(m as ShaderMaterial).shader = load("res://shaders/surface_item.gdshader")
		(m as ShaderMaterial).set_shader_parameter("wear", lerpf(-0.10, 0.07, step))
	_cache[key] = m
	return m


## Раздаёт материалы всем сеткам по именам слотов модели.
static func dress(root: Node, local: bool = false) -> void:
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for i: int in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, get_mat(src.resource_name if src else "iron", local))
