extends Node2D

## Phase 1 Graybox + Silhouette & Lanes of Light Test Arena.
## Includes sunlit pool background silhouettes, glowing floor lane + reflection,
## platforms, pogo practice pillars, Rest Bench ("기억의 창가"), and Chapter 1 Boss.

@onready var camera: Camera2D = $Camera2D
@onready var player: CharacterBody2D = $Player
@onready var bench_area: Area2D = $BenchArea


func _ready() -> void:
	BulletPool.clear_active()
	HitFeel.reset_effects()
	HitFeel.register_camera(camera)
	GameState.enable_graybox_mode()
	bench_area.body_entered.connect(_on_bench_entered)
	bench_area.body_exited.connect(_on_bench_exited)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_shake"):
		HitFeel.cycle_shake_scale()
	elif event.is_action_pressed("restart_arena"):
		BulletPool.clear_active()
		HitFeel.reset_effects()
		get_tree().reload_current_scene()


func _on_bench_entered(body: Node) -> void:
	if body == player:
		player.set_near_bench(true)


func _on_bench_exited(body: Node) -> void:
	if body == player:
		player.set_near_bench(false)


func _draw() -> void:
	# Chapter 1 Morning Pool Silhouette Background (gradient sky + arched windows + shafts of light)
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.08, 0.18, 0.24, 1.0))
	draw_rect(Rect2(0, 0, 1280, 320), Color(0.14, 0.29, 0.36, 0.55))

	# Distant sunlit pool windows + diagonal light shafts
	for i in range(3):
		var wx := 90.0 + i * 150.0
		draw_rect(Rect2(wx, 95, 95, 250), Color(0.75, 0.90, 0.88, 0.14))
		var shaft := PackedVector2Array([
			Vector2(wx, 345),
			Vector2(wx + 95, 345),
			Vector2(wx + 290, 585),
			Vector2(wx + 165, 585),
		])
		draw_colored_polygon(shaft, Color(0.75, 0.95, 0.94, 0.055))

	# Dark water reflection zone below the floor lane (y = 585..720)
	draw_rect(Rect2(0, 585, 1280, 135), Color(0.03, 0.08, 0.12, 0.96))

	# Luminous horizontal swimming lane lines
	draw_line(Vector2(0, 585), Vector2(1280, 585), Color(0.62, 0.96, 0.97, 0.95), 3.0, true)
	draw_line(Vector2(0, 588), Vector2(1280, 588), Color(0.45, 0.90, 0.94, 0.28), 10.0, true)
	draw_line(Vector2(0, 290), Vector2(1280, 290), Color(0.62, 0.96, 0.97, 0.20), 1.5, true)

	# Visuals for platforms & pogo pillars
	# Left & center floating luminous platforms
	draw_rect(Rect2(270, 460, 160, 10), Color(0.05, 0.09, 0.13, 0.95))
	draw_line(Vector2(270, 460), Vector2(430, 460), Color(0.65, 0.96, 0.98, 0.9), 2.5, true)

	draw_rect(Rect2(540, 385, 170, 10), Color(0.05, 0.09, 0.13, 0.95))
	draw_line(Vector2(540, 385), Vector2(710, 385), Color(0.65, 0.96, 0.98, 0.9), 2.5, true)

	# Pogo practice crystal pillar (x = 480)
	var pillar := PackedVector2Array([
		Vector2(470, 585),
		Vector2(480, 520),
		Vector2(490, 585),
	])
	draw_colored_polygon(pillar, Color(0.95, 0.48, 0.44, 0.9))

	# Rest Bench ("기억의 창가") on far left (x = 85..155)
	draw_rect(Rect2(90, 560, 64, 6), Color(0.92, 0.88, 0.72, 0.9))
	draw_line(Vector2(98, 566), Vector2(98, 585), Color(0.75, 0.80, 0.85, 0.8), 3.0)
	draw_line(Vector2(146, 566), Vector2(146, 585), Color(0.75, 0.80, 0.85, 0.8), 3.0)
	draw_circle(Vector2(122, 540), 12.0, Color(0.95, 0.90, 0.70, 0.16))
