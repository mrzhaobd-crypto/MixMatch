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
   assert.ok(r.ok);return r.json();
 };
 await start();
 assert.equal((await send('recipes')).length,25);
 assert.equal((await send('flavorProfiles')).length,25);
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
 assert.equal((await send('preferences'))[0].bitter,4);
 assert.equal((await send('favorites'))[0].recipeId,3);
 const review=(await send('feedback'))[0];
 assert.equal(review.memo,'수정');assert.equal(review.rating,'너무 달아요');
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
