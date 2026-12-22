const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs'), os=require('node:os'),path=require('node:path');
const createApp=require('./start.cjs');
test('isolated session: GET catalog, PATCH favorite, POST review and restart', async t=>{
 const folder=fs.mkdtempSync(path.join(os.tmpdir(),'mixmatch-'));
 const file=path.join(folder,'db.json');
 let server;
 t.after(()=>{server?.close();fs.rmSync(folder,{recursive:true});});
 async function start() {
   server=await new Promise(resolve=>{const s=createApp(file).listen(0,'127.0.0.1',()=>resolve(s))});
 }
 const send=async(route,method='GET',data)=>{
   const r=await fetch('http://127.0.0.1:'+server.address().port+'/'+route,{method,
    headers:{'content-type':'application/json','origin':'http://localhost:4318'},body:JSON.stringify(data)});
   assert.equal(r.headers.get('access-control-allow-origin'),'http://localhost:4318');
   console.log(method,route,r.status);
   assert.ok(r.ok);return r.json();
 };
 await start();
 assert.equal((await send('recipes')).length,16);
 const {taste}=await send('profile');
 await send('profile','PATCH',{favorites:[1]});
 await send('feedback','POST',{rating:'딱 좋아요',recipeId:1,memo:'테스트'});
 await new Promise(resolve=>server.close(resolve));
 await start();
 assert.deepEqual(await send('profile'),{taste,favorites:[1]});
 assert.equal((await send('feedback'))[0].memo,'테스트');
});
