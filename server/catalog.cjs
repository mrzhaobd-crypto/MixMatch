// The public educational test endpoint is used by default. No private key in Flutter.
const base='https://www.thecocktaildb.com/api/json/v1/'+(process.env.COCKTAILDB_KEY || '1')+'/';
const recipes=require('./db.seed.json').recipes;
const external=new Map(recipes.filter(r=>r.photo).map(r=>[r.drinkId,r]));
const cache=new Map();
async function cached(key,read){
  const slot=cache.get(key);
  if(slot && slot.until>Date.now())return slot.value;
  if(cache.size>=100)cache.delete(cache.keys().next().value);
  const value=read().catch(e=>{cache.delete(key);throw e;});
  cache.set(key,{value,until:Date.now()+3600000});
  return value;
}
async function data(path){
  const response=await fetch(base+path,{signal:AbortSignal.timeout(4800)});
  if(!response.ok)throw Error('upstream');
  const obj=await response.json();
  if(obj.drinks!==null&&!Array.isArray(obj.drinks))throw Error('format');
  return obj.drinks||[];
}
function details(d){
 const ingredients=[];
 for(let i=1;i<=15;i++){
   const name=d['strIngredient'+i]?.trim();
   if(name)ingredients.push({name,amount:d['strMeasure'+i]?.trim()||'—'});
 }
 return {id:d.idDrink,name:d.strDrink,glass:d.strGlass,steps:d.strInstructions,ingredients};
}
module.exports=function catalog(app){
 app.get('/catalog/search',async(req,res)=>{
  const term=String(req.query.q||'').trim();
  if(!term||term.length>55)return res.sendStatus(400);
  try{
   const drinks=await cached('s:'+term,()=>data('search.php?s='+encodeURIComponent(term)));
   res.json(drinks.map(d=>d.idDrink).filter(id=>external.has(id)));
  }catch{res.sendStatus(502);}
 });
 app.get('/catalog/:id',async(req,res)=>{
  const id=req.params.id;
  if(!external.has(id))return res.sendStatus(404);
  try{
    const drinks=await cached('d:'+id,()=>data('lookup.php?i='+id));
    const row=drinks.find(d=>d.idDrink===id);
    if(!row)return res.sendStatus(404);
    res.json(details(row));
  }catch{res.sendStatus(502);}
 });
 app.get('/photo/:id',async(req,res)=>{
  const drink=external.get(req.params.id);
  if(!drink)return res.sendStatus(404);
  try{
   const bytes=await cached('p:'+drink.id,async()=>{
    const response=await fetch(drink.photo+'/medium',{signal:AbortSignal.timeout(6500)});
    if(!response.ok||!response.headers.get('content-type')?.startsWith('image/'))throw Error('photo');
    return Buffer.from(await response.arrayBuffer());
   });
   res.set('Cache-Control','public, max-age=3600').type('image/jpeg').send(bytes);
  }catch{res.sendStatus(502);}
 });
};
