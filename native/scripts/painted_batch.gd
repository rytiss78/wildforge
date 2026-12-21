extends RefCounted
class_name PaintedBatch

static func collect(node: Node3D,result: Array,skip_hidden: bool=true):
	for child in node.get_children():
		if child is MeshInstance3D:
			if not skip_hidden or child.visible: result.append(child)
		elif child is Node3D: collect(child,result,skip_hidden)

static var surface_cache={}
static var materials={}

static func merge(root: Node3D,nodes: Array) -> ArrayMesh:
	var vertices=PackedVector3Array();var normals=PackedVector3Array();var colors=PackedColorArray();var uvs=PackedVector2Array();var indices=PackedInt32Array()
	var root_inverse=root.global_transform.affine_inverse()
	for node in nodes:
		if node.mesh==null: continue
		var transform=root_inverse*node.global_transform
		var normal_transform=transform.basis.inverse().transposed()
		var color: Color=node.get_meta("paint_color",Color.WHITE)
		if node.material_override is StandardMaterial3D:
			if not node.has_meta("paint_color"): color=node.material_override.albedo_color
			if node.material_override.albedo_texture!=null:
				color.a=.4 if "bark" in node.material_override.albedo_texture.resource_path else .7
		var cache_key=node.mesh.get_instance_id()
		if node.mesh!=ToonArt.shared_ball:
			var arrays_list=[]
			for i in range(node.mesh.get_surface_count()): arrays_list.append(node.mesh.surface_get_arrays(i))
			surface_cache[cache_key]=arrays_list
		if not surface_cache.has(cache_key):
			var cached=[]
			for i in range(node.mesh.get_surface_count()): cached.append(node.mesh.surface_get_arrays(i))
			surface_cache[cache_key]=cached
		for surface in range(surface_cache[cache_key].size()):
			var arrays=surface_cache[cache_key][surface]
			var source_material=node.material_override if node.material_override!=null else node.get_surface_override_material(surface)
			if source_material==null: source_material=node.mesh.surface_get_material(surface)
			if source_material is StandardMaterial3D:
				color=source_material.albedo_color
				var texture=source_material.albedo_texture
				color.a=.4 if texture!=null and "bark" in texture.resource_path else .7 if texture!=null and "stone" in texture.resource_path else 1.0
			# Preserve the authored flame tag through scenery batching without another draw call.
			if str(node.name).begins_with("SpectralFlame"): color.a=.9
			var source_uv=arrays[Mesh.ARRAY_TEX_UV]
			var source=arrays[Mesh.ARRAY_VERTEX];var source_normals=arrays[Mesh.ARRAY_NORMAL];var source_indices=arrays[Mesh.ARRAY_INDEX]
			var start=vertices.size()
			for i in range(source.size()):
				vertices.append(transform*source[i]);normals.append((normal_transform*source_normals[i]).normalized());colors.append(color);uvs.append(source_uv[i] if source_uv!=null and source_uv.size()>i else Vector2(source[i].x,source[i].y))
			if source_indices!=null and source_indices.size()>0:
				for index in source_indices: indices.append(start+index)
			else:
				for index in range(source.size()): indices.append(start+index)
		if node.mesh!=ToonArt.shared_ball: surface_cache.erase(cache_key)
	var output=[];output.resize(Mesh.ARRAY_MAX);output[Mesh.ARRAY_VERTEX]=vertices;output[Mesh.ARRAY_NORMAL]=normals;output[Mesh.ARRAY_COLOR]=colors;output[Mesh.ARRAY_TEX_UV]=uvs;output[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,output)
	return mesh

const CANOPY="""
if(canopy_wind && VERTEX.y>1.8){
 vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float gust=sin(TIME*1.23-wp.x*.31-wp.z*.17-sin(wp.z*.24));
 VERTEX+=transpose(mat3(MODEL_MATRIX))*vec3(.16,0.,.08)*gust*smoothstep(1.8,8.,VERTEX.y);
}
"""

static func material(animated: bool=false) -> ShaderMaterial:
	if materials.has(animated):
		var copy=materials[animated].duplicate()
		if copy.next_pass: copy.next_pass=copy.next_pass.duplicate()
		return copy
	var shader=Shader.new()
	shader.code="""shader_type spatial;
uniform sampler2D paper:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D bark:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 tint=vec3(1.0);
uniform float corruption=0.0;
uniform bool fade_near=false;
uniform bool glacier=false;
uniform vec3 hero_position=vec3(0.0);
uniform float clock=0.0;
uniform float moving=0.0;
uniform float attack=0.0;
uniform float airborne=0.0;
// Death: the body erodes top-down into ink (DeathFx drives 0 -> 1).
uniform float dissolve=0.0;
varying vec3 dissolve_p;
void vertex(){
	dissolve_p=VERTEX;
	if(VERTEX.y<.45){VERTEX.z+=sin(clock*12.0+sign(VERTEX.x)*1.57)*.11*moving;}
	else{VERTEX.y+=sin(clock*12.0)*.025*moving;}
	if(abs(VERTEX.x)>.43&&VERTEX.y>.45&&VERTEX.y<1.16){VERTEX.z-=attack*.13;}
	if(abs(VERTEX.x)>.4){VERTEX.y+=sin(clock*8.0)*smoothstep(.4,1.2,abs(VERTEX.x))*.10*airborne;}
}
void fragment(){float melt=0.0;if(dissolve>0.0){vec3 q=dissolve_p*4.0;float n=.5+.25*sin(q.x*1.7+sin(q.y*2.3))+.25*sin(q.z*2.1+q.y*1.3+sin(q.x*1.1));float t=n*.65+(1.0-clamp(dissolve_p.y/2.4,0.0,1.0))*.35;if(t<dissolve){discard;}melt=1.0-smoothstep(dissolve,dissolve+.12,t);}vec3 paint=COLOR.a<.5?texture(bark,UV*vec2(1.0,2.0)).rgb:COLOR.a<.8?texture(stone,UV).rgb:texture(paper,UV*.7).rgb;ALBEDO=pow(COLOR.rgb,vec3(2.2))*tint*mix(vec3(1.0),paint*1.3,.32);ALBEDO=mix(ALBEDO,ALBEDO*vec3(.48,.38,.57),corruption);if(COLOR.a>.85 && COLOR.a<.95){EMISSION=pow(COLOR.rgb,vec3(2.2))*1.7;}ALBEDO=mix(ALBEDO,vec3(.03,.035,.05),max(melt,dissolve*.75));EMISSION+=vec3(.32,.14,.5)*melt*.7;ROUGHNESS=1.0;SPECULAR=0.0;}
"""
	if animated:
		# Enemies stand out from the ground and scenery in every biome (user report,
		# October 24: they blended in): a warm rim light along the silhouette, and a
		# slight self-light so bodies read brighter than the ground around them.
		shader.code=shader.code.replace("uniform float dissolve=0.0;","uniform float dissolve=0.0;
uniform vec3 rim_color=vec3(1.0,.62,.34);
uniform float hit_flash=0.0;
uniform float rim_strength=1.8;")
		shader.code=shader.code.replace("ROUGHNESS=1.0;SPECULAR=0.0;}","ROUGHNESS=1.0;SPECULAR=0.0;float rim=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),1.8);EMISSION+=(rim_color*rim*rim_strength+ALBEDO*.22)*(1.0-dissolve);ALBEDO=mix(ALBEDO,vec3(1.,.92,.74),hit_flash*.88);EMISSION+=vec3(.82,.76,.63)*hit_flash;}")
	if not animated:
		shader.code=shader.code.replace("void vertex(){","uniform bool canopy_wind=false;varying vec3 world_position;void vertex(){"+CANOPY+"world_position=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;if(!canopy_wind && !glacier && COLOR.g>COLOR.r*1.04 && VERTEX.y>2.0){VERTEX.x+=sin(TIME*1.3+VERTEX.z*.2)*.05;}")
		shader.code=shader.code.replace("void fragment(){", "void fragment(){"+sightline_cutaway("world_position"))
		shader.code=shader.code.replace("ROUGHNESS=1.0;SPECULAR=0.0;}", """ROUGHNESS=1.0;SPECULAR=0.0;
	if(glacier){
		// Blue strata under the polished faces. Bend the deeper layer with
		// the view, keeping the outer frost and cutaway fixed to the stone.
		vec3 ray=normalize(world_position-CAMERA_POSITION_WORLD);
		vec2 q=vec2(dissolve_p.x+dissolve_p.z,dissolve_p.y);
		vec2 deep=q+vec2(ray.x+ray.z,ray.y)*1.3;
		float vein=abs(sin(deep.x*.41+sin(deep.y*.57))+.78*cos(deep.y*.47+deep.x*.25));
		float frost=texture(paper,q*.055).r;
		float band=.5+.5*sin(q.y*1.6+sin(q.x*.47)*.34+frost*4.);
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float thread=1.-smoothstep(.007,.036+fwidth(vein),vein);
		ALBEDO*=.74+.24*band+frost*.38;
		EMISSION+=vec3(.11,.52,.7)*(.075+.19*thread+.25*rim+.1*frost+.05*band);
		ROUGHNESS=.23;SPECULAR=.43;
	}
}""")
		shader.code=shader.code.replace('if(VERTEX.y<.45)','if(false)').replace('else{VERTEX.y+=sin(clock*12.0)*.025*moving;}','').replace('if(abs(VERTEX.x)>.43','if(false&&abs(VERTEX.x)>.43')
	var material=ShaderMaterial.new();material.shader=shader;material.set_shader_parameter("paper",load("res://assets/illustrated/paper.png"))
	material.set_shader_parameter("bark",load("res://assets/illustrated/bark.png"));material.set_shader_parameter("stone",load("res://assets/illustrated/stone.png"))
	material.next_pass=ToonArt.outline
	if not animated:
		var contour=ShaderMaterial.new();var contour_shader=Shader.new()
		contour_shader.code="shader_type spatial;render_mode unshaded,cull_front;uniform bool canopy_wind=false;uniform bool fade_near=false;uniform vec3 hero_position=vec3(0.0);varying vec3 p;void vertex(){"+CANOPY+"VERTEX+=NORMAL*.012;p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}void fragment(){"+sightline_cutaway("p")+"ALBEDO=vec3(.025,.038,.045);}"
		contour.shader=contour_shader;material.next_pass=contour
	materials[animated]=material.duplicate()
	if material.next_pass: materials[animated].next_pass=material.next_pass.duplicate()
	return material

# Apply the same cutaway to paint and outlines so silhouettes do not remain as ghosts.
static func sightline_cutaway(position_name: String) -> String:
	return """
	if(fade_near){
		vec3 eye=INV_VIEW_MATRIX[3].xyz;
		vec3 ray=hero_position+vec3(0.0,.9,0.0)-eye;
		float fraction=dot(POSITION_NAME-eye,ray)/max(dot(ray,ray),.01);
		float separation=length(POSITION_NAME-(eye+ray*clamp(fraction,0.0,1.0)));
		float radius=mix(.65,1.65,clamp(fraction,0.0,1.0));
		float cut=(1.0-smoothstep(radius*.65,radius,separation))*step(.02,fraction)*(1.0-step(1.02,fraction));
		float stipple=fract(dot(floor(FRAGCOORD.xy),vec2(.75487766,.56984029)));
		if(cut>.02 && stipple<cut*.97){discard;}
	}
	""".replace("POSITION_NAME",position_name)
