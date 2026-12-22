// Local classroom demo for one phone. Separate database, only on private Wi-Fi.
const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const http=require('node:http'),crypto=require('node:crypto');
const routeFile=path.join(__dirname,'.native-route');
const ip=(os.networkInterfaces().en0||[]).find(a=>a.family==='IPv4'&&/^(192\.168\.|10\.|172\.(1[6-9]|2\d|3[01])\.)/.test(a.address))?.address;
if(!ip) throw Error('请把 Mac 和 iPhone 连到同一个私人 Wi-Fi。');
if(!fs.existsSync(routeFile))fs.writeFileSync(routeFile,crypto.randomUUID(),{mode:0o600});
const route='/'+fs.readFileSync(routeFile,'utf8').trim();
if(process.argv.includes('--endpoint')){
 console.log('http://'+ip+':4321'+route);
}else{
 const app=require('./start.cjs')(path.join(__dirname,'phone-native.json'));
 const server=http.createServer((req,res)=>{
   if(!req.url.startsWith(route+'/')){res.writeHead(404);return res.end();}
   req.url=req.url.slice(route.length);
   const resource=req.url.slice(1).split(/[/?]/)[0];
   res.on('finish',()=>console.log(req.method,resource,res.statusCode));
   app(req,res);
 });
 server.listen(4321,ip,()=>console.log('MixMatch iOS · 本机服务运行中。手机需连接同一私人 Wi-Fi。按 Control+C 停止。'));
 server.on('error',e=>{console.error(e.code==='EADDRINUSE'?'iPhone 服务端口已在使用。':e.message);process.exit(1)});
}
