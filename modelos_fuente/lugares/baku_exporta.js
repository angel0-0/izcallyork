// Baku: arma los objetos desde intermedio/<id>.bin, guarda el .blend, exporta el GLB y saca hoja de vistas.
const id = params.id, base = params.base, dir = base + '/modelos_fuente/lugares';
await ba.session.reset({ width: 1280, height: 800, fps: 24 });
const idx = JSON.parse(fs.read(dir + '/intermedio/' + id + '.json')); const raw = fs.read_bytes(dir + '/intermedio/' + id + '.bin'); const buf = raw.buffer.slice(raw.byteOffset, raw.byteOffset + raw.byteLength);
const mats = {}; for (const [n, c] of Object.entries(idx.materiales)) { const m = D.materials.new(n); m.use_nodes = true; const tr = /^vidrio/.test(n) ? .45 : 1; m.diffuse_color = [c[0], c[1], c[2], params.opaco ? 1 : tr]; const b = m.node_tree.nodes.get('Principled BSDF'); b.inputs.get('Base Color').default_value = [c[0], c[1], c[2], 1]; b.inputs.get('Roughness').default_value = .9; mats[n] = m; }
const nombres = []; for (const g of idx.grupos) { const me = D.meshes.new(g.nombre), ob = D.objects.new(g.nombre, me); C.scene.collection.objects.link(ob); for (const n of g.mats) me.materials.append(mats[n]);
  const o = { object: g.nombre, positions: new Float32Array(buf, g.p[0], g.p[1]), face_vertices: new Int32Array(buf, g.f[0], g.f[1]), face_sizes: new Int32Array(buf, g.n[0], g.n[1]), material_indices: new Int32Array(buf, g.i[0], g.i[1]) }; if (g.u) o.uvs = new Float32Array(buf, g.u[0], g.u[1]); await bulk.mesh_upload(o); nombres.push(g.nombre); }
const r = await ba.export.glb({ path: base + '/web/modelos/lugares/' + id + '.glb', objects: nombres });
await ba.session.save({ path: dir + '/' + id + '.blend' });
return { r, nombres };
