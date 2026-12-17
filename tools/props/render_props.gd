extends SceneTree
## 0.9: pre-render de los objetos 3D del mundo (rocas, árboles, ruinas...) a sprites, con la cámara del original
## (Main Camera de default_assets: perspectiva FOV 26°, inclinada 40° hacia abajo → aquí ortográfica a 40°).
## Material como Unlit/TintedUnlitShader: textura × tinte, sin luz.
## Uso (necesita pantalla: xvfb-run): godot --rendering-driver opengl3 --script res://tools/props/render_props.gd -- <props.json> <dir_tex> <salida> [ppu=64] [solo=a,b]
## Escribe <salida>/<objeto>/<n>.png y <salida>/anclas.json con el punto del suelo (0,0,0) en píxeles de cada imagen.

const PITCH := 40.0
const SS := 2   # supermuestreo

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var dtex: String = a[1]
	var sal: String = a[2]
	var ppu := float(a[3]) if a.size() > 3 else 64.0
	var solo: Array = a[4].split(",") if a.size() > 4 else []
	DirAccess.make_dir_recursive_absolute(sal)
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	root.add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-PITCH, 0, 0)
	cam.near = 0.05
	cam.far = 400.0
	vp.add_child(cam)
	cam.current = true
	var texs := {}
	var anclas := {}
	var c40 := cos(deg_to_rad(PITCH))
	var s40 := sin(deg_to_rad(PITCH))
	for nombre in datos:
		if solo.size() > 0 and not solo.has(nombre):
			continue
		var info: Dictionary = datos[nombre]
		DirAccess.make_dir_recursive_absolute(sal + "/" + nombre)
		var lista := []
		var n := 0
		for v in info.variantes:
			var nodo := Node3D.new()
			vp.add_child(nodo)
			# límites en pantalla (x, y de pantalla en unidades)
			var mnx := INF; var mxx := -INF; var mny := INF; var mxy := -INF
			for p in v.partes:
				if bool(p.sombra):
					continue   # la sombra del original (malla negra) se sustituye por una sombra suave en el juego
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var vs: Array = p.v
				var uv: Array = p.uv
				var cnt := vs.size() / 3
				for k in cnt:
					var ux := float(vs[k * 3]); var uy := float(vs[k * 3 + 1]); var uz := float(vs[k * 3 + 2])
					st.set_uv(Vector2(float(uv[k * 2]), 1.0 - float(uv[k * 2 + 1])))
					st.add_vertex(Vector3(ux, uy, -uz))   # Unity (izq.) → Godot (der.)
					var sx := ux
					var sy := uy * c40 + uz * s40
					mnx = min(mnx, sx); mxx = max(mxx, sx); mny = min(mny, sy); mxy = max(mxy, sy)
				for idx in p.i:
					st.add_index(int(idx))
				var mi := MeshInstance3D.new()
				mi.mesh = st.commit()
				var mat := StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				var tn: String = p.tex
				if not texs.has(tn):
					var im := Image.load_from_file(dtex + "/" + tn + ".png")
					texs[tn] = ImageTexture.create_from_image(im) if im else null
				mat.albedo_texture = texs[tn]
				var col: Array = p.color
				mat.albedo_color = Color(float(col[0]), float(col[1]), float(col[2]), float(col[3]))
				if bool(p.sombra):
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					mat.render_priority = -1
					mat.no_depth_test = true
				else:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.4
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				mi.material_override = mat
				nodo.add_child(mi)
			if mnx == INF:
				nodo.free()
				continue
			var marg := 0.15
			mnx -= marg; mxx += marg; mny -= marg; mxy += marg
			var w := int(ceil((mxx - mnx) * ppu))
			var h := int(ceil((mxy - mny) * ppu))
			if w < 2 or h < 2 or w > 2048 or h > 2048:
				print("  tamaño raro ", nombre, " ", w, "x", h)
				w = clampi(w, 2, 2048); h = clampi(h, 2, 2048)
			vp.size = Vector2i(w * SS, h * SS)
			cam.size = float(h) / ppu
			# centro de pantalla (cx, cy) → posición de cámara: x = cx; plano y·cos + z·sin = cy
			var cx := (mnx + mxx) * 0.5
			var cy := (mny + mxy) * 0.5
			var fwd := Vector3(0, -s40, -c40)          # hacia donde mira (Godot)
			var up := Vector3(0, c40, -s40)
			cam.position = Vector3(cx, 0, 0) + up * cy - fwd * 150.0
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.resize(w, h, Image.INTERPOLATE_LANCZOS)
			var ruta := "%s/%s/%d.png" % [sal, nombre, n]
			img.save_png(ruta)
			# el origen (0,0,0) cae en pantalla en (0,0): en la imagen, x = -mnx·ppu, y = (mxy - 0)·ppu
			lista.append([snappedf(-mnx * ppu, 0.1), snappedf(mxy * ppu, 0.1), w, h])
			n += 1
			nodo.free()
		anclas[nombre] = lista
		print(nombre, " ", lista.size())
	var f := FileAccess.open(sal + "/anclas.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(anclas))
	f.close()
	quit()
