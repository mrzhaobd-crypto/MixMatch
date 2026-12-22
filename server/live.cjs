const dir=require('fs').mkdtempSync(require('os').tmpdir()+'/mixmatch-');
const s=require('./start.cjs')(dir+'/db.json').listen(0,'127.0.0.1',async()=>{
try{
 const url='http://127.0.0.1:'+s.address().port+'/';
 for(const path of ['catalog/search?q=Mojito','catalog/11000','catalog/ingredients','flavorProfiles']){
  const r=await fetch(url+path); console.log(path,r.status,(await r.text()).slice(0,80));
  if(!r.ok)process.exitCode=1;
 }
 const ids=require('./db.seed.json').recipes.filter(r=>r.photo).map(r=>r.drinkId);
 const failed=[];
 for(let i=0;i<ids.length;i+=3) await Promise.all(ids.slice(i,i+3).map(async id=>{
  const r=await fetch(url+'photo/'+id); if(!r.ok)failed.push(id);await r.arrayBuffer();
 }));
 console.log('images',ids.length,'failed',failed);
 if(failed.length) process.exitCode=1;
}finally{s.close();require('fs').rmSync(dir,{recursive:true});}
});
