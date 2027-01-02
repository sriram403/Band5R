class_name MistPane
extends MeshInstance3D
## A sheet somebody can leave marks on: a misted window (a finger wipes it clear) or a dash top (tea stains it).
## Flat in its own x / y, its face to +Z. `marks` is the picture, white where it was touched.

const PX := 200.0                 ## px a metre
const CODE := "
shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D marks : filter_linear;
uniform float mist = 0.0;
uniform float down = 0.0;
uniform float soft = 0.0;
uniform bool stain = false;
uniform float warm = 0.0;
void fragment() {
	vec2 at = UV - vec2(0.0, down);
	if (at.y < 0.0) { discard; }
	float m = texture(marks, at).r;
	ALBEDO = stain ? vec3(0.50, 0.29, 0.14) : vec3(0.93, 0.95, 0.97);
	EMISSION = stain ? vec3(0.05, 0.03, 0.012) : vec3(0.16);
	float edge = soft > 0.0 ? smoothstep(0.0, soft, UV.x) : 1.0;
	// warm air from below: it clears from the dash upwards
	edge *= mix(1.0, smoothstep(0.0, 0.35, 1.25 * mist - UV.y + 0.15), warm);
	ALPHA = stain ? m * 0.8 : mist * edge * (1.0 - m * 0.95);
}"

static var _shader: Shader
var size := Vector2.ONE
var image: Image
var stamps := 0                   ## touches so far
var mist := 0.0:
	set(v):
		mist = v
		visible = stain or v > 0.01
		(material_override as ShaderMaterial).set_shader_parameter("mist", v)
var down := 0.0:                  ## m the glass is wound down
	set(v):
		down = v
		(material_override as ShaderMaterial).set_shader_parameter("down", v / size.y)
var warm := 0.0:                  ## the heater blows on it
	set(v):
		warm = v
		(material_override as ShaderMaterial).set_shader_parameter("warm", v)
var stain := false
var _tex: ImageTexture
var _dirty := false


static func make(size_: Vector2, stain_ := false, soft := 0.0) -> MistPane:
	var p := MistPane.new()
	p.size = size_
	p.stain = stain_
	var q := QuadMesh.new()
	q.size = size_
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.image = Image.create_empty(int(size_.x * PX), int(size_.y * PX), false, Image.FORMAT_L8)
	p._tex = ImageTexture.create_from_image(p.image)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.render_priority = 1
	m.set_shader_parameter("marks", p._tex)
	m.set_shader_parameter("stain", stain_)
	m.set_shader_parameter("soft", soft)
	p.material_override = m
	p.mist = 0.0
	return p


## Where a look from `from` along `dir` (world) meets the sheet, in its own x / y; INF: beside it.
func hit(from: Vector3, dir: Vector3) -> Vector2:
	var inv := global_transform.affine_inverse()
	var a := inv * from
	var d := inv.basis * dir
	if d.z > -0.001 or a.z < 0.0:
		return Vector2.INF
	var at := a - d * (a.z / d.z)
	var half := size * 0.5
	return Vector2(at.x, at.y) if absf(at.x) < half.x and absf(at.y) < half.y and at.y + down < half.y else Vector2.INF


## A touch from `a` to `b` (own x / y), `r` m thick.
func stroke(a: Vector2, b: Vector2, r := 0.017, v := 1.0) -> void:
	var n := maxi(1, int(a.distance_to(b) * PX / 2.0))
	for k in n + 1:
		_dot(a.lerp(b, float(k) / n), r * PX, v)
	stamps += 1
	_dirty = true


func _dot(at: Vector2, r: float, v: float) -> void:
	var c := Vector2(at.x + size.x * 0.5, size.y * 0.5 - at.y - down) * PX
	for y in range(maxi(0, int(c.y - r)), mini(image.get_height(), int(c.y + r) + 2)):
		for x in range(maxi(0, int(c.x - r)), mini(image.get_width(), int(c.x + r) + 2)):
			var w := clampf(r + 0.5 - Vector2(x, y).distance_to(c), 0.0, 1.0) * v
			if w > image.get_pixel(x, y).r:
				image.set_pixel(x, y, Color(w, w, w))


## The marks at `k` of their strength: what a finger leaves on dry glass.
func fade(k: float) -> void:
	image.adjust_bcs(k, 1.0, 1.0)
	_dirty = true


func mark_at(at: Vector2) -> float:
	var c := Vector2(at.x + size.x * 0.5, size.y * 0.5 - at.y - down) * PX
	return image.get_pixel(clampi(int(c.x), 0, image.get_width() - 1), clampi(int(c.y), 0, image.get_height() - 1)).r


func _process(_d: float) -> void:
	if _dirty:
		_dirty = false
		_tex.update(image)


func to_text() -> String:
	return Marshalls.raw_to_base64(image.save_png_to_buffer()) if stamps > 0 else ""


func from_text(s: String) -> void:
	image.fill(Color.BLACK)
	stamps = 0
	var im := Image.new()
	if s != "" and im.load_png_from_buffer(Marshalls.base64_to_raw(s)) == OK and im.get_size() == image.get_size():
		im.convert(Image.FORMAT_L8)
		image = im
		stamps = 1
	_dirty = true
