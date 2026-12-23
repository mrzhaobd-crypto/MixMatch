const path=require('node:path'),fs=require('node:fs');
const json=require('json-server');
const seed=require('./db.seed.json');
function recipeIds(recipes){
  const ids=new Set();
  for(const r of recipes){
    if(!Number.isSafeInteger(r.id)||r.id<=0||ids.has(r.id))throw Error('Invalid or duplicate recipe ID');
    ids.add(r.id);
  }
  return ids;
}
const ids=recipeIds(seed.recipes);
const ingredients=new Set(seed.recipes.flatMap(r=>Object.keys(r.ingredients)));
function prepare(file){
  if(!fs.existsSync(file)) return fs.copyFileSync(path.join(__dirname,'db.seed.json'),file);
  const old=JSON.parse(fs.readFileSync(file));
  const version=old.meta?.version??1;
  if(version===seed.meta.version||version===2)recipeIds(old.recipes);
  if(version===seed.meta.version)return;
  let upgraded;
  if(version===2 && ['preferences','favorites','makes','feedback'].every(k=>Array.isArray(old[k]))){
    // Only replace the read-only catalog. Never reassign a user's saved recipe ID.
    if(!Array.isArray(old.recipes)||old.recipes.some(r=>!seed.recipes.some(n=>n.id===r.id && n.drinkId===r.drinkId))){
      throw Error('Unexpected recipe ID mapping');
    }
    upgraded={...old,meta:{...old.meta,...seed.meta},recipes:seed.recipes,flavorProfiles:seed.flavorProfiles};
  }else if(version===1 && old.profile && Array.isArray(old.feedback)){
    upgraded={...seed,preferences:[{...seed.preferences[0],...old.profile.taste}],
      favorites:old.profile.favorites.map((recipeId,i)=>({id:i+1,recipeId})),feedback:old.feedback};
  }else throw Error('Unknown db format');
  fs.copyFileSync(file,file+'.v'+version+'-'+Date.now()+'.bak',fs.constants.COPYFILE_EXCL);
  fs.writeFileSync(file+'.tmp',JSON.stringify(upgraded,null,2));
  fs.renameSync(file+'.tmp',file);
}
function validTaste(t){
 return ['sweet','sour','bitter'].every(k=>Number.isInteger(t[k])&&t[k]>=1&&t[k]<=5)
 && ['light','fizz'].every(k=>[true,false,null].includes(t[k]))
 && ['prefer','avoid','owned'].every(k=>Array.isArray(t[k])&&t[k].every(x=>ingredients.has(x)))
 && !t.prefer.some(x=>t.avoid.includes(x)) && typeof t.onlyOwned==='boolean' && (!t.onlyOwned||t.owned.length>0);
}
function createApp(file=path.join(__dirname,'db.json')){
  prepare(file);
  const app=json.create(),router=json.router(file);
  app.use((req,res,next)=>{
    res.set('X-App','MixMatch');
    const origin=req.headers.origin;
    if(origin && ['http://localhost:4318','http://127.0.0.1:4318'].includes(origin)){
      res.set('Access-Control-Allow-Origin',origin);
      res.set('Access-Control-Allow-Headers','Content-Type');
      res.set('Access-Control-Allow-Methods','GET, PATCH, POST, DELETE, OPTIONS');
      if(req.method==='OPTIONS')return res.sendStatus(204);
    }else if(origin && origin!=='http://'+req.headers.host && req.method!=='GET')return res.sendStatus(403);
    next();
  });
  app.use(json.defaults({static:path.resolve(__dirname,'../build/web'),noCors:true,logger:require.main===module}));
  require('./catalog.cjs')(app);
  app.use(json.bodyParser);
  app.use((req,res,next)=>{
   res.set('Cache-Control','no-store');
   const match=/^\/(recipes|flavorProfiles|preferences|favorites|feedback|makes)(?:\/(\d+))?$/.exec(req.path);
   if(!match)return res.sendStatus(404);
   const [,resource,num]=match, method=req.method;
   if(method==='GET')return next();
   if(method==='DELETE' && num && ['favorites','feedback','makes'].includes(resource))return next();
   if(!req.is('application/json'))return res.sendStatus(415);
   const patch=method==='PATCH'&&num, post=method==='POST'&&!num;
   const existing=patch&&router.db.get(resource).find({id:Number(num)}).value();
   if(patch&&!existing)return res.sendStatus(404);
   const item={...existing,...req.body};
   const keys=Object.keys(req.body);
   const allowed=list=>keys.every(k=>list.includes(k));
   if(resource==='preferences' && (patch||post) && allowed(['sweet','sour','bitter','light','fizz','prefer','avoid','owned','onlyOwned']) && validTaste(item))return next();
   if(!ids.has(item.recipeId))return res.sendStatus(400);
   if(resource==='favorites' && post && allowed(['recipeId'])){
     if(router.db.get('favorites').find({recipeId:item.recipeId}).value())return res.sendStatus(409);
     return next();
   }
   if(item.created!==undefined&&!Number.isFinite(Date.parse(item.created)))return res.sendStatus(400);
   if(resource==='makes'&&post&&allowed(['recipeId','created'])&&item.created)return next();
   if(resource==='feedback' && (post||patch) && allowed(patch?['memo','rating']:['recipeId','created','memo','rating']) &&
     typeof item.memo==='string'&&[...new Intl.Segmenter().segment(item.memo)].length<=300&&
     ['너무 달아요','너무 셔요','딱 좋아요','아쉬워요'].includes(item.rating)){
     req.body.drinkId=seed.recipes.find(r=>r.id===item.recipeId).drinkId;
     req.body.memo=item.memo.trim();return next();
   }
   res.sendStatus(400);
  });
  app.use(router);
  return app;
}
module.exports=createApp;
if(require.main===module){
 const port=Number(process.env.PORT||4317),host=process.env.HOST||'127.0.0.1';
 createApp().listen(port,host,()=>console.log('MixMatch http://'+host+':'+port));
}
