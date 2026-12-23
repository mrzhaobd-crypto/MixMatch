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
 // Only explain names that appear both in the API and our Korean recipes.
 const labels={
  'Aperol':'아페롤','Bitters':'비터스','Cachaca':'카샤사','Campari':'캄파리',
  'Champagne':'샴페인','Cherry':'체리','Coca-Cola':'콜라','Coconut cream':'코코넛크림',
  'Coffee liqueur':'커피리큐르','Cognac':'코냑','Cranberry juice':'크랜베리',
  'Espresso':'에스프레소','Gin':'진','Ginger ale':'진저에일','Grapefruit juice':'자몽',
  'Grenadine':'석류시럽','Heavy cream':'생크림','Lemon':'레몬','Lime':'라임',
  'Mint':'민트','Orange':'오렌지','Peach schnapps':'복숭아리큐르','Pineapple':'파인애플',
  'Prosecco':'프로세코','Rum':'럼','Salt':'소금','Simple syrup':'시럽','Soda water':'탄산수',
  'Sugar':'설탕','Sweet vermouth':'스위트베르무트','Tequila':'데킬라','Tonic water':'토닉워터',
  'Amaretto':'아마레토','Apricot brandy':'살구브랜디','Banana':'바나나','Blue Curacao':'블루큐라소',
  'Cherry brandy':'체리브랜디','Cinnamon':'계피스틱','Cloves':'정향','Coffee':'커피',
  'Creme de Cassis':'카시스리큐르','Creme de Cacao':'카카오리큐르','Drambuie':'드람뷔',
  'Dry Vermouth':'드라이베르무트','Galliano':'갈리아노','Ginger beer':'진저비어',
  'Green Chartreuse':'그린샤르트뢰즈','Honey':'꿀','Maraschino Liqueur':'마라스키노',
  'Nutmeg':'넛맥','Olive':'올리브','Pisco':'피스코','Red wine':'레드와인','Strawberries':'딸기',
  'Tomato juice':'토마토주스','Water':'물','Worcestershire sauce':'우스터소스',
  'Yellow Chartreuse':'옐로샤르트뢰즈','Absinthe':'압생트',
  'Triple sec':'트리플섹','Vodka':'보드카','Whiskey':'위스키','Whisky':'위스키'
 };
 app.get('/catalog/ingredients',async(req,res)=>{
  try{
   const rows=await cached('ingredients',()=>data('list.php?i=list'));
   const available=new Set(rows.map(d=>d.strIngredient1.trim().toLowerCase()));
   res.json(Object.entries(labels).filter(([en])=>available.has(en.toLowerCase()))
     .map(([en,ko])=>({en,ko})));
  }catch{res.sendStatus(502);}
 });
 app.get('/catalog/:id',async(req,res)=>{
  const id=req.params.id;
  if(!external.has(id))return res.sendStatus(404);
  try{
    const drinks=await cached('d:'+id,()=>data('lookup.php?i='+id));
    const row=drinks.find(d=>d.idDrink===id);
    if(!row)return res.json(null);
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
