// hoja de vistas de trabajo: params.vistas=[{label,location,target,lens}], params.ocultar=[regex], params.salida
C.scene.display.shading.light='STUDIO'; C.scene.display.shading.color_type='MATERIAL';
if (params.terreno && !D.objects.get('zz_terreno')) { const t = JSON.parse(fs.read(params.terreno)), me = D.meshes.new('zz_terreno'), ob = D.objects.new('zz_terreno', me), m = D.materials.new('zz_terreno'); m.diffuse_color = [.2, .42, .1, 1]; me.materials.append(m); C.scene.collection.objects.link(ob); await bulk.mesh_upload({ object: 'zz_terreno', positions: new Float32Array(t.V), face_vertices: new Int32Array(t.F), face_sizes: new Int32Array(t.N), material_indices: new Int32Array(t.N.length) }); }
for (const o of Array.from(D.objects)) o.hide_render = (params.ocultar||[]).some(x=>new RegExp(x).test(o.name));
try{C.scene.display.shading.show_cavity=true;}catch(e){}
return await ba.render.contact_sheet({ path: params.salida, preset: 'workbench', views: params.vistas, tile_width: params.tw||640, tile_height: params.th||420, cols: params.cols||2 });
