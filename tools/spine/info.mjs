import fs from "fs"; import * as spine from "@esotericsoftware/spine-core";
const dir=process.argv[2]; 
for (const name of process.argv.slice(3)) {
 const atlas=new spine.TextureAtlas(fs.readFileSync(dir+"/"+name+".atlas.txt","utf8"));
 for (const p of atlas.pages) p.setTexture({getImage:()=>({width:p.width||1,height:p.height||1}),setFilters(){},setWraps(){},dispose(){}});
 const b=new spine.SkeletonBinary(new spine.AtlasAttachmentLoader(atlas));
 const d=b.readSkeletonData(new Uint8Array(fs.readFileSync(dir+"/"+name+".skel.bytes")));
 console.log(name, "| skins:", d.skins.map(s=>s.name).join(",").slice(0,300), "| anims:", d.animations.map(a=>a.name).join(","));
}
