class_name Weather
extends GPUParticles3D
## 카메라를 따라다니며 흩날리는 낙엽·눈. 카메라 앞쪽 상자 안에서만 뿌려서 적은 수로도 가득해 보인다.

enum Kind { LEAVES, SNOW }

@export var kind := Kind.LEAVES

const AHEAD := 20.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	local_coords = false
	fixed_fps = 0
	interpolate = false
	custom_aabb = AABB(Vector3.ONE * -80, Vector3.ONE * 160)
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(30, 9, 30)
	mat.direction = Vector3(0.6, -1, 0.2)
	mat.particle_flag_rotate_y = true
	mat.angle_max = 360.0
	mat.turbulence_enabled = true
	mat.turbulence_noise_strength = 1.2
	mat.turbulence_noise_scale = 3.0
	if kind == Kind.LEAVES:
		amount = 170
		lifetime = 5.0
		mat.spread = 30.0
		mat.initial_velocity_min = 1.0
		mat.initial_velocity_max = 2.4
		mat.gravity = Vector3(0.4, -0.5, 0)
		mat.angular_velocity_min = -220.0
		mat.angular_velocity_max = 220.0
		mat.scale_min = 0.5
		mat.scale_max = 1.1
		mat.color_initial_ramp = _ramp(MapleScenery.LEAVES)
		draw_pass_1 = _tilted_leaf()
	else:
		amount = 520
		lifetime = 5.0
		mat.spread = 25.0
		mat.initial_velocity_min = 1.4
		mat.initial_velocity_max = 2.6
		mat.gravity = Vector3(0.2, -0.3, 0)
		mat.scale_min = 0.6
		mat.scale_max = 1.5
		var flake := SphereMesh.new()
		flake.radius = 0.055
		flake.height = 0.11
		flake.radial_segments = 6
		flake.rings = 3
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = Color.WHITE
		fm.grow = true
		flake.material = fm
		draw_pass_1 = flake
	process_material = mat
	preprocess = lifetime


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		var ahead := -camera.global_basis.z
		ahead.y = 0.0
		global_position = camera.global_position + ahead.normalized() * AHEAD + Vector3.UP * 5.0


static func _ramp(colors: Array[Color]) -> GradientTexture1D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array()
	g.colors = PackedColorArray()
	for i in colors.size():
		g.add_point(float(i) / colors.size(), colors[i])
	var tex := GradientTexture1D.new()
	tex.gradient = g
	return tex


## 돌면서 팔랑거려 보이도록 비스듬히 눕힌 잎
func _tilted_leaf() -> ArrayMesh:
	var leaf := RoadBuilder.leaf_mesh(0.3)
	var arrays := leaf.surface_get_arrays(0)
	var tilt := Basis(Vector3.RIGHT, 0.9)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		verts[i] = tilt * verts[i]
		normals[i] = tilt * normals[i]
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, leaf.surface_get_material(0))
	return mesh
