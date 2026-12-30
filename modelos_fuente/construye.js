// Construye un vehículo, lo revisa en hoja de contacto y lo exporta. params: {modelo, salida, hoja, exportar}
import * as L from './lib.js';
const nombre = params.modelo;
await ba.session.reset({ width: 960, height: 640, fps: 30 });
const mod = await import('./' + nombre + '.js');
Object.assign(L.COLORES, mod.colores || {}); // color de fábrica de cada modelo
const t0 = Date.now();
const { nodos, info } = mod.default();
C.view_layer.update();
let tris = 0; const porNodo = {}, mats = {};
const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
for (const o of nodos) {
  tris += o['tris']; porNodo[o.name] = o['tris'];
  const M = o.matrix_world, n = o.data.vertices.length, co = new Float32Array(3 * n); o.data.vertices.foreach_get('co', co);
  const m = [0, 1, 2].map((r) => [0, 1, 2, 3].map((c) => M[r][c]));
  for (let i = 0; i < n; i++) for (let k = 0; k < 3; k++) { const v = m[k][0] * co[3 * i] + m[k][1] * co[3 * i + 1] + m[k][2] * co[3 * i + 2] + m[k][3]; lo[k] = Math.min(lo[k], v); hi[k] = Math.max(hi[k], v); }
  for (const x of Array.from(o.data.materials)) mats[x.name] = (mats[x.name] || 0) + 1;
}
const ms = Date.now() - t0, largo = hi[1] - lo[1];
const res = { nombre, tris, casco: nodos[0]['casco'], porMat: nodos[0]['porMat'], porNodo, mats: Object.keys(mats), lo, hi, ms };
if (params.exportar) {
  const r = await ba.export.glb({ path: params.exportar, objects: nodos.map((o) => o.name) });
  res.exp = r;
}
if (params.hoja) {
  comic();
  const d = Math.max(largo, 2.2) * (params.zoom ?? 1), c = [0, (hi[1] + lo[1]) / 2, (hi[2]) * 0.45];
  const v = (label, x, y, z, lens = 50) => ({ label, location: [c[0] + x * d, c[1] + y * d, c[2] + z * d], target: c, lens });
  const vistas = params.vistas || [v('frente 3/4', 1.05, 1.25, 0.55), v('atras 3/4', -1.05, -1.25, 0.60), v('lado', 1.75, 0, 0.02), v('frente', 0, 1.6, 0.1)];
  const r = await ba.render.contact_sheet({ path: params.hoja, preset: params.preset || 'eevee_fast', samples: 8, cols: params.cols ?? 2, tile_width: params.tw ?? 800, tile_height: params.th ?? 520, views: vistas });
  res.hoja = r.path;
}
res.info = info;

function comic() {
  const w = D.worlds.new('cielo'); C.scene.world = w; w.use_nodes = true;
  const bg = Array.from(w.node_tree.nodes).find((x) => x.type === 'BACKGROUND'); if (bg) { bg.inputs.get('Color').default_value = [0.42, 0.50, 0.55, 1]; bg.inputs.get('Strength').default_value = 0.6; }
  C.scene.view_settings.view_transform = 'Standard';
  const s = D.objects.new('sol', D.lights.new('sol', 'SUN')); s.data.energy = 3; s.rotation_euler = [0.75, 0.25, 0.6]; s.data.use_shadow = false; C.scene.collection.objects.link(s);
  for (const m of Array.from(D.materials)) {
    if (!L.COLORES[m.name]) continue; const nt = m.node_tree, col = Array.from(m.diffuse_color); nt.nodes.clear();
    const d = nt.nodes.new('ShaderNodeBsdfDiffuse'), sr = nt.nodes.new('ShaderNodeShaderToRGB'), bw = nt.nodes.new('ShaderNodeRGBToBW'), cr = nt.nodes.new('ShaderNodeValToRGB'), mx = nt.nodes.new('ShaderNodeMix'), em = nt.nodes.new('ShaderNodeEmission'), o = nt.nodes.new('ShaderNodeOutputMaterial');
    d.inputs.get('Color').default_value = [1, 1, 1, 1];
    const e = cr.color_ramp; e.interpolation = 'CONSTANT'; e.elements[0].position = 0; e.elements[0].color = [0.42, 0.42, 0.48, 1]; e.elements[1].position = 0.42; e.elements[1].color = [0.75, 0.75, 0.78, 1]; const x = e.elements.new(0.85); x.color = [1.05, 1.05, 1.0, 1];
    mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs.get('Factor').default_value = 1; mx.inputs.get('A').default_value = [col[0], col[1], col[2], 1];
    nt.links.new(d.outputs[0], sr.inputs[0]); nt.links.new(sr.outputs[0], bw.inputs[0]); nt.links.new(bw.outputs[0], cr.inputs[0]); nt.links.new(cr.outputs[0], mx.inputs.get('B')); nt.links.new(mx.outputs.get('Result'), em.inputs[0]);
    if (m.name === 'vidrio') { const t = nt.nodes.new('ShaderNodeBsdfTransparent'), ms = nt.nodes.new('ShaderNodeMixShader'); ms.inputs[0].default_value = 0.45; nt.links.new(t.outputs[0], ms.inputs[1]); nt.links.new(em.outputs[0], ms.inputs[2]); nt.links.new(ms.outputs[0], o.inputs[0]); m.surface_render_method = 'BLENDED'; } else nt.links.new(em.outputs[0], o.inputs[0]);
    m.use_backface_culling = m.name !== 'vidrio';
  }
}
return res;
