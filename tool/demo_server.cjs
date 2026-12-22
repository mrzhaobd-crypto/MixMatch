// Listen on loopback for the iOS simulator only. Delete the test DB on exit.
const fs=require('node:fs'),os=require('node:os'),http=require('node:http'),path=require('node:path');
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'mm-sim-')),file=path.join(tmp,'db.json');
process.on('exit',()=>fs.rmSync(tmp,{recursive:true,force:true}));
process.on('SIGTERM',()=>process.exit(0));
const app=require('../server/start.cjs')(file);
let start;
http.createServer((req,res)=>{
 const reply=r=>r.end('MixMatch-demo');
 switch(req.url){
  case '/demo/ready': console.log('ready');return reply(res);
  case '/demo/start': console.log('waiting');start=res;return;
  case '/demo/record':
   if(!start){res.writeHead(409);return res.end();}
   reply(start);start=null;return reply(res);
  case '/demo/done': {
   const data=JSON.parse(fs.readFileSync(file));
   const ok=data.preferences[0].avoid.includes('민트')&&data.favorites[0]?.recipeId===1&&
      data.makes[0]?.recipeId===1&&data.feedback[0]?.rating==='너무 달아요';
   console.log(ok?'verified':'failed');return reply(res);
  }
  case '/demo/error':console.log('failed');return reply(res);
  default:app(req,res);
 }
}).listen(4391,'127.0.0.1',()=>console.log('listening'));
setTimeout(()=>process.exit(1),240000).unref();
