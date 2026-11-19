class_name Sombreadores
extends RefCounted
## Materiales con sombreadores generados por código: fachadas con ventanas, asfalto con textura.

static var _fachada: Shader
static var _asfalto: Shader
static var _ropa: Shader


static func fachada(base: Color, ventana: Color, semilla: float) -> ShaderMaterial:
	if _fachada == null:
		_fachada = Shader.new()
		_fachada.code = """
shader_type spatial;
uniform vec4 base_color : source_color = vec4(0.4, 0.4, 0.4, 1.0);
uniform vec4 window_color : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float seed = 0.0;
varying vec3 vpos;
varying vec3 vnorm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453);
}

void vertex() {
	vpos = VERTEX;
	vnorm = NORMAL;
}

void fragment() {
	vec3 n = abs(vnorm);
	if (n.y > 0.9) {
		ALBEDO = base_color.rgb * 0.75;
		ROUGHNESS = 0.95;
	} else {
		vec2 uv = (n.x > n.z) ? vec2(vpos.z, vpos.y) : vec2(vpos.x, vpos.y);
		vec2 g = uv / vec2(2.8, 3.4);
		vec2 id = floor(g);
		vec2 f = fract(g);
		float win = step(0.2, f.x) * step(f.x, 0.8) * step(0.28, f.y) * step(f.y, 0.82);
		float lit = step(0.58, hash(id));
		float vari = 0.85 + 0.25 * hash(id + vec2(3.0, 7.0));
		float manchas = 0.9 + 0.1 * hash(floor(uv * 2.0) + vec2(11.0, 5.0));
		float marco = 1.0 - win;
		vec3 vidrio = mix(vec3(0.04, 0.07, 0.11), window_color.rgb, lit);
		ALBEDO = mix(base_color.rgb * vari * manchas, vidrio, win);
		EMISSION = win * lit * window_color.rgb * 1.5;
		ROUGHNESS = mix(0.95, 0.25, win);
		METALLIC = win * 0.2;
		// cornisa oscura entre pisos
		float piso = smoothstep(0.0, 0.06, f.y) * (1.0 - smoothstep(0.94, 1.0, f.y));
		ALBEDO *= mix(0.7, 1.0, piso * marco + win);
	}
}
"""
	var m := ShaderMaterial.new()
	m.shader = _fachada
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("window_color", ventana)
	m.set_shader_parameter("seed", semilla)
	return m


static func asfalto(base: Color) -> ShaderMaterial:
	if _asfalto == null:
		_asfalto = Shader.new()
		_asfalto.code = """
shader_type spatial;
uniform vec4 base_color : source_color = vec4(0.11, 0.11, 0.12, 1.0);
varying vec3 wp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grano = hash(floor(wp.xz * 14.0));
	float mancha = hash(floor(wp.xz * 0.6));
	float grieta = step(0.985, hash(floor(wp.xz * 3.0))) * 0.5;
	vec3 c = base_color.rgb * (0.8 + 0.4 * grano) * (0.85 + 0.3 * mancha);
	c -= vec3(grieta * 0.08);
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _asfalto
	m.set_shader_parameter("base_color", base)
	return m


## Ropa para el maniquí (que es de una sola pieza): camisa, pantalón, botas y piel según la altura del cuerpo.
static func ropa(camisa: Color, pantalon: Color, piel: Color, camuflaje: bool = false, manga: float = 0.62, interior: bool = false, textura: Texture2D = null) -> ShaderMaterial:
	if _ropa == null:
		_ropa = Shader.new()
		_ropa.code = """
shader_type spatial;
uniform vec4 camisa : source_color = vec4(0.5, 0.2, 0.2, 1.0);
uniform vec4 pantalon : source_color = vec4(0.15, 0.17, 0.25, 1.0);
uniform vec4 piel : source_color = vec4(0.72, 0.52, 0.4, 1.0);
uniform float camo = 0.0;
uniform float manga = 0.62;
uniform float interior = 0.0;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float usa_tex = 0.0;
varying vec3 lp;
varying vec2 uvv;

vec3 camuflar(vec3 base, vec3 p) {
	float n = sin(p.x * 17.0 + p.z * 5.0) * sin(p.y * 14.0 + p.x * 3.0) + sin(p.z * 21.0 + p.y * 9.0);
	float m = sin(p.x * 9.0 + p.y * 13.0) * sin(p.z * 8.0 + p.x * 11.0);
	if (n > 0.6) {
		return vec3(0.07, 0.13, 0.06);
	}
	if (n < -0.6) {
		return vec3(0.27, 0.19, 0.09);
	}
	if (m > 0.55) {
		return vec3(0.45, 0.4, 0.24);
	}
	return base;
}

void vertex() {
	lp = VERTEX;
	uvv = UV;
}

void fragment() {
	float y = lp.y;
	vec3 c = piel.rgb;
	float tel = 1.0;
	if (usa_tex > 0.5) {
		vec3 t = texture(tex, uvv).rgb;
		c = t;
		tel = mix(1.0, dot(t, vec3(0.3, 0.59, 0.11)) * 1.6 + 0.2, 0.3);
	}
	if (y < 0.09) {
		c = vec3(0.05, 0.05, 0.06);
	} else if (y < 0.93) {
		c = pantalon.rgb * tel;
		if (camo > 0.5) {
			c = camuflar(c, lp);
		}
	} else if (y < 1.5) {
		if (abs(lp.x) < manga) {
			c = camisa.rgb * tel;
			if (camo > 0.5) {
				c = camuflar(c, lp);
			}
			if (interior > 0.5 && y > 1.3 && abs(lp.x) < 0.075 && lp.z > 0.0) {
				c = vec3(0.8, 0.07, 0.07);
			}
		}
	}
	if (y > 0.89 && y < 0.95) {
		c = vec3(0.07, 0.06, 0.05);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _ropa
	m.set_shader_parameter("camisa", camisa)
	m.set_shader_parameter("pantalon", pantalon)
	m.set_shader_parameter("piel", piel)
	m.set_shader_parameter("camo", 1.0 if camuflaje else 0.0)
	m.set_shader_parameter("manga", manga)
	m.set_shader_parameter("interior", 1.0 if interior else 0.0)
	if textura != null:
		m.set_shader_parameter("tex", textura)
		m.set_shader_parameter("usa_tex", 1.0)
	return m
