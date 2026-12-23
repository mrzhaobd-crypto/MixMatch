const test=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const createApp=require('./start.cjs');
test('private test DB: migration, validation, CRUD and restart',async t=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'mixmatch-')),file=path.join(dir,'db.json');
 fs.writeFileSync(file,JSON.stringify({profile:{taste:{sweet:4},favorites:[2]},feedback:[{recipeId:2,id:1,rating:'딱 좋아요',memo:''}]}));
 let server;
 t.after(()=>{server?.close();fs.rmSync(dir,{recursive:true});});
 async function start(){
   server=await new Promise(resolve=>{const s=createApp(file).listen(0,'127.0.0.1',()=>resolve(s))});
 }
 const send=async(route,method='GET',data,expected)=>{
   const r=await fetch('http://127.0.0.1:'+server.address().port+'/'+route,{method,
    headers:{'content-type':'application/json',origin:'http://localhost:4318'},body:JSON.stringify(data)});
   assert.equal(r.headers.get('access-control-allow-origin'),'http://localhost:4318');
   console.log(method,route,r.status);
   if(expected){assert.equal(r.status,expected);return;}
   assert.ok(r.ok);
   const response=await r.json();
   if(method==='POST'||method==='PATCH')console.log(JSON.stringify({request:data,response}));
   return response;
 };
 await start();
 assert.equal((await send('recipes')).length,100);
 assert.equal((await send('flavorProfiles')).length,100);
 assert.equal((await send('preferences'))[0].sweet,4);
 assert.equal((await send('favorites'))[0].recipeId,2);
 await send('preferences/1','PATCH',{bitter:6},400);
 await send('preferences/1','PATCH',{avoid:['진'],prefer:['진']},400);
 await send('preferences/1','PATCH',{bitter:4,owned:['진']});
 await send('favorites/1','DELETE');
 await send('favorites','POST',{recipeId:3});
 await send('favorites','POST',{recipeId:3},409);
 await send('feedback','POST',{recipeId:2,rating:'딱 좋아요',memo:'a'.repeat(301)},400);
 await send('feedback','POST',{recipeId:2,rating:'',memo:''},400);
 const j=await send('feedback','POST',{recipeId:3,rating:'딱 좋아요',memo:'테스트'});
 await send('feedback/'+j.id,'PATCH',{rating:'너무 달아요',memo:'  수정  '});
 await send('feedback/1','DELETE');
 await send('makes','POST',{recipeId:3,created:new Date().toISOString()});
 await new Promise(resolve=>server.close(resolve));await start();
 const saved=(await send('preferences'))[0];
 assert.equal(saved.bitter,4);
 assert.equal((await send('favorites'))[0].recipeId,3);
 const review=(await send('feedback'))[0];
 assert.equal(review.drinkId,require('./db.seed.json').recipes.find(r=>r.id===3).drinkId);
 assert.equal(review.memo,'수정');assert.equal(review.rating,'너무 달아요');
 console.log('RESTART '+JSON.stringify({preferences:saved,feedback:review}));
 const make=(await send('makes'))[0];assert.equal(make.recipeId,3);
 await send('makes/'+make.id,'DELETE');assert.deepEqual(await send('makes'),[]);
});
test('QR pairing rejects unpaired addresses and grants only the first phone',()=>{
 const pair=require('./phone.cjs')((req,res)=>res.writeHead(200),'single');
 const visit=(ip,url)=>{
   let status;
   pair({socket:{remoteAddress:ip},url},{setHeader(){},writeHead(n){status=n},end(){}});
   return status;
 };
 assert.equal(visit('a','/recipes'),403);assert.equal(visit('a','/join/single'),303);
 assert.equal(visit('b','/join/single'),403);assert.equal(visit('b','/recipes'),403);
 assert.equal(visit('a','/recipes'),200);
});
test('catalog: upstream failure, retry, ingredient intersection and missing detail',async t=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'mixmatch-'));
 const server=createApp(path.join(dir,'db.json')).listen(0,'127.0.0.1');
 await require('node:events').once(server,'listening');
 t.after(()=>{server.close();fs.rmSync(dir,{recursive:true});});
 const realFetch=globalThis.fetch;
 const local=route=>realFetch('http://127.0.0.1:'+server.address().port+'/catalog/'+route);
 let calls=0;
 t.mock.method(globalThis,'fetch',async url=>{
   if(url.endsWith('lookup.php?i=11000'))return Response.json({drinks:null});
   assert.ok(url.endsWith('list.php?i=list'));
   if(++calls===1)return new Response('',{status:503});
   return Response.json({drinks:[{strIngredient1:'GIN'},{strIngredient1:'Other'}]});
 });
 assert.equal((await local('ingredients')).status,502);
 for(let i=0;i<2;i++)assert.deepEqual(await (await local('ingredients')).json(),[{ko:'진',en:'Gin'}]);
 assert.equal(calls,2);
 assert.equal(await (await local('11000')).json(),null);
 assert.equal((await local('unknown')).status,404);
});
test('25 → 100: immutable IDs, backup, user tables preserved across restart',t=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'mm-upgrade-')),file=path.join(dir,'db.json');
 t.after(()=>fs.rmSync(dir,{recursive:true}));
 const seed=require('./db.seed.json');
 const before={meta:{version:2},recipes:seed.recipes.slice(0,25),flavorProfiles:seed.flavorProfiles.slice(0,25),
  preferences:[{...seed.preferences[0],avoid:['민트'],owned:['라임']}],
  favorites:[{id:4,recipeId:25}],makes:[{id:9,recipeId:2}],feedback:[{id:5,recipeId:1,rating:'딱 좋아요',memo:'테스트'}]};
 fs.writeFileSync(file,JSON.stringify(before));
 createApp(file);createApp(file);
 const after=JSON.parse(fs.readFileSync(file));
 assert.equal(after.recipes.length,100);
 assert.deepEqual(after.recipes.slice(0,25),before.recipes);
 assert.deepEqual(after.flavorProfiles.slice(0,25),before.flavorProfiles);
 for(const key of ['preferences','feedback','favorites','makes'])assert.deepEqual(after[key],before[key]);
 const backups=fs.readdirSync(dir).filter(f=>f.endsWith('.bak'));
 assert.equal(backups.length,1);
 assert.deepEqual(JSON.parse(fs.readFileSync(path.join(dir,backups[0]))),before);
 const conflict=JSON.stringify({...before,recipes:[{id:1,drinkId:'unrecognized'}]});
 fs.writeFileSync(file,conflict);
 assert.throws(()=>createApp(file),/Unexpected/);
 assert.equal(fs.readFileSync(file,'utf8'),conflict);
});
test('invalid local IDs never modify an existing DB or start migration',t=>{
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'mm-id-')),file=path.join(dir,'db.json');
 t.after(()=>fs.rmSync(dir,{recursive:true}));
 const seed=require('./db.seed.json');
 for(const version of [2,seed.meta.version]){
  for(const id of [1,0,-1,'2',null]){
   const raw=JSON.stringify({...seed,meta:{version},recipes:[seed.recipes[0],{...seed.recipes[1],id}]});
   fs.writeFileSync(file,raw);
   assert.throws(()=>createApp(file),/Invalid or duplicate recipe ID/);
   assert.equal(fs.readFileSync(file,'utf8'),raw);
   assert.deepEqual(fs.readdirSync(dir),['db.json']);
  }
 }
});
