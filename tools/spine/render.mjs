// Pre-renderiza animaciones Spine 4.1 de Wizard with a Gun a cuadros PNG (para Godot/Android).
// Uso: node render.mjs <carpeta con X.json, X.atlas, páginas png> <X> <salida> <fps> <escala> "<skin1,skin2,...>" <anim1> <anim2> ...
import fs from "fs"; import path from "path";
import { createCanvas, loadImage } from "canvas";
import * as spine from "@esotericsoftware/spine-core";
const [dir, name, out, fpsS, scaleS, skinsS, ...anims] = process.argv.slice(2);
const fps = +fpsS, scale = +scaleS;
const EXP = +(process.env.EXPANDIR || 0.4);
const atlasText = fs.readFileSync(path.join(dir, name + ".atlas.txt"), "utf8");
const atlas = new spine.TextureAtlas(atlasText);
const pages = {};
for (const p of atlas.pages) {
  let img = await loadImage(path.join(dir, p.name));
  // Unity importó algunas páginas a menor tamaño: se reescalan al tamaño del atlas (spine-core usa el tamaño real de la imagen para las UV de las mallas)
  if (p.width && (img.width !== p.width || img.height !== p.height)) {
    const cv = createCanvas(p.width, p.height); cv.getContext("2d").drawImage(img, 0, 0, p.width, p.height); img = cv;
  }
  pages[p.name] = img;
  p.setTexture({ getImage: () => img, setFilters(){}, setWraps(){}, dispose(){} });
}
const json = new spine.SkeletonBinary(new spine.AtlasAttachmentLoader(atlas));
json.scale = scale;
const data = json.readSkeletonData(new Uint8Array(fs.readFileSync(path.join(dir, name + ".skel.bytes"))));
const sk = new spine.Skeleton(data);
const skin = new spine.Skin("mix");
for (const s of skinsS.split(",").filter(Boolean)) { const k = data.findSkin(s); if (!k) { console.error("sin skin", s); continue; } skin.addSkin(k); }
sk.setSkin(skin); sk.setSlotsToSetupPose();
const state = new spine.AnimationState(new spine.AnimationStateData(data));

function drawTri(ctx, img, x0,y0,x1,y1,x2,y2, u0,v0,u1,v1,u2,v2) {
  // mapeo afín del triángulo de textura al de pantalla
  if (![x0,y0,x1,y1,x2,y2].every(v => Number.isFinite(v) && Math.abs(v) < 1e5)) { globalThis.MALOS = (globalThis.MALOS||0)+1; return; }
  ctx.save(); ctx.beginPath(); ctx.moveTo(x0,y0); ctx.lineTo(x1,y1); ctx.lineTo(x2,y2); ctx.closePath(); ctx.clip();
  const w=img.width,h=img.height; u0*=w;u1*=w;u2*=w;v0*=h;v1*=h;v2*=h;
  const det = (u1-u0)*(v2-v0)-(u2-u0)*(v1-v0); if (Math.abs(det)<1e-6) { ctx.restore(); return; }
  const a=((x1-x0)*(v2-v0)-(x2-x0)*(v1-v0))/det, b=((y1-y0)*(v2-v0)-(y2-y0)*(v1-v0))/det;
  const c=((x2-x0)*(u1-u0)-(x1-x0)*(u2-u0))/det, d=((y2-y0)*(u1-u0)-(y1-y0)*(u2-u0))/det;
  const e=x0-a*u0-c*v0, f=y0-b*u0-d*v0;
  // 0.19: una matriz rota (NaN, infinita o degenerada) deja a cairo en error «out of memory»: ese triángulo no se dibuja
  if (![a,b,c,d,e,f].every(Number.isFinite) || Math.abs(a*d-b*c) < 1e-9 || Math.abs(a*d-b*c) > 1e7) { ctx.restore(); return; }
  ctx.setTransform(a,b,c,d,e,f); ctx.drawImage(img,0,0); ctx.restore();
}
const QUAD=[0,1,2,2,3,0];
function render(ctx, ox, oy) {
  let verts = new Float32Array(4096*2);
  for (const slot of sk.drawOrder) {
    if (!slot.bone.active) continue;
    const att = slot.getAttachment(); if (!att) continue;
    let tris, uvs, n;
    if (att instanceof spine.RegionAttachment) { att.computeWorldVertices(slot, verts, 0, 2); tris=QUAD; uvs=att.uvs; }
    else if (att instanceof spine.MeshAttachment) { n=att.worldVerticesLength; if (n > verts.length) verts = new Float32Array(n); att.computeWorldVertices(slot,0,n,verts,0,2); tris=att.triangles; uvs=att.uvs; }
    else continue;
    const img = att.region.texture.getImage();
    const col = slot.color, ac = att.color; const alpha = col.a*ac.a*sk.color.a; if (alpha<=0) continue;
    ctx.globalAlpha = alpha;
    ctx.globalCompositeOperation = slot.data.blendMode===spine.BlendMode.Additive ? "lighter" : "source-over";
    for (let i=0;i<tris.length;i+=3) {
      const a=tris[i]*2,b=tris[i+1]*2,c=tris[i+2]*2;
      // pequeño engorde de 0.4 px para tapar costuras
      const cx=(verts[a]+verts[b]+verts[c])/3, cy=(verts[a+1]+verts[b+1]+verts[c+1])/3;
      const g=(x,y)=>{const dx=x-cx,dy=y-cy,l=Math.hypot(dx,dy)||1;return [x+dx/l*EXP,y+dy/l*EXP]};
      const [x0,y0]=g(ox+verts[a],oy-verts[a+1]),[x1,y1]=g(ox+verts[b],oy-verts[b+1]),[x2,y2]=g(ox+verts[c],oy-verts[c+1]);
      drawTri(ctx,img,x0,y0,x1,y1,x2,y2,uvs[a],uvs[a+1],uvs[b],uvs[b+1],uvs[c],uvs[c+1]);
    }
  }
  ctx.globalAlpha=1; ctx.globalCompositeOperation="source-over";
}
fs.mkdirSync(out, { recursive: true });
const meta = { fps, anims: {} };
for (const par of anims) {
  const [alias, an] = par.includes("=") ? par.split("=") : [par.replace(/[^\w]+/g,"_"), par];
  // 0.11.2: capas "base+modificador+..." (sistema de apuntado del original: pose, sprite del arma, orden de dibujo, ángulo)
  const capas = an.split("+");
  if (capas.some(c => !data.findAnimation(c))) { console.error("sin anim", an); continue; }
  const a = data.findAnimation(capas[0]);
  const poner = (t) => { sk.setToSetupPose(); state.clearTracks(); capas.forEach((c, i) => state.setAnimation(i, c, true)); state.update(t); state.apply(sk); sk.updateWorldTransform(); };
  const total = Math.max(1, Math.round(a.duration * fps));
  const MAXF = +(process.env.MAXF || 24);
  const frames = Math.min(total, MAXF); const fpsReal = frames < total ? frames / a.duration : fps;
  const tf = (f) => frames < total ? f * a.duration / frames : f / fps;
  // límites comunes
  let minX=1e9,minY=1e9,maxX=-1e9,maxY=-1e9; const off=new spine.Vector2(), size=new spine.Vector2();
  for (let f=0; f<frames; f++) { poner(tf(f));
    sk.getBounds(off,size,[]); minX=Math.min(minX,off.x);minY=Math.min(minY,off.y);maxX=Math.max(maxX,off.x+size.x);maxY=Math.max(maxY,off.y+size.y); }
  // 0.8: algunas animaciones (aliento, rayos, saltos) tienen efectos que se van muy lejos: el cuadro se recorta alrededor del cuerpo
  const MAXD = +(process.env.MAXDIM || 0);
  if (MAXD > 0) { minX = Math.max(minX, -MAXD / 2); maxX = Math.min(maxX, MAXD / 2); minY = Math.max(minY, -MAXD * 0.25); maxY = Math.min(maxY, MAXD * 0.75); }
  console.error("bounds",an,minX,minY,maxX,maxY);
  const pad=4; let W=Math.ceil(maxX-minX)+pad*2, H=Math.ceil(maxY-minY)+pad*2; W+=W%2; H+=H%2;
  const cols=Math.max(1,Math.min(frames,8,Math.floor(8192/W))), rows=Math.ceil(frames/cols);
  const sheet = createCanvas(W*cols, H*rows); const sctx = sheet.getContext("2d");
  if (process.env.SIN_AA) sctx.antialias = "none";
  // 0.19: cada cuadro se pinta en su propio lienzo; si cairo lo deja en error (pasa en algún cuadro de ciertos
  // esqueletos, p. ej. chaos-manowar), se repite el último cuadro bueno en vez de romper toda la hoja
  let bueno = null;
  for (let f=0; f<frames; f++) { poner(tf(f));
    const fx=(f%cols)*W, fy=Math.floor(f/cols)*H;
    let cv = createCanvas(W, H); const cx = cv.getContext("2d"); if (process.env.SIN_AA) cx.antialias = "none";
    render(cx, pad-minX, pad+maxY);
    try { cv.toBuffer("image/png"); bueno = cv; } catch (e) { console.error("cuadro roto", f, "se repite el anterior"); cv = bueno; }
    if (cv) sctx.drawImage(cv, fx, fy); }
  const safe = alias;
  fs.writeFileSync(path.join(out, safe + ".png"), sheet.toBuffer("image/png"));
  // pivote: el origen del esqueleto (pies) dentro del cuadro
  meta.anims[safe] = { fps: +fpsReal.toFixed(3), frames, cols, w: W, h: H, pivot: [pad-minX, pad+maxY], loop: !/morir|atacar|esquivar|beber|cambiar|tele_/.test(alias) };
  console.log(an, frames, W, H, globalThis.MALOS ? "tri descartados " + globalThis.MALOS : "");
}
fs.writeFileSync(path.join(out, "meta.json"), JSON.stringify(meta, null, 1));
