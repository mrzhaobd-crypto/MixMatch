// A short-lived pairing link authorizes one phone's LAN address for this run.
// Phone data is isolated from the desktop demonstration and excluded from Git.
const http=require('node:http'),path=require('node:path'),os=require('node:os');
const fs=require('node:fs'),crypto=require('node:crypto');
const qr=require('qrcode-generator'),createApp=require('./start.cjs');
function pairing(app,token){
 let paired;
 return (req,res)=>{
  const ip=req.socket.remoteAddress;
  res.setHeader('Referrer-Policy','no-referrer');
  if(!paired&&req.url==='/join/'+token){
   paired=ip;
   res.writeHead(303,{Location:'/', 'Cache-Control':'no-store'});return res.end();
  }
  if(ip!==paired){res.writeHead(403);return res.end('Open the QR code on your iPhone first.');}
  app(req,res);
 };
}
module.exports=pairing;
if(require.main===module){
 const address=(os.networkInterfaces().en0||[]).find(a=>a.family==='IPv4'&&/^(192\.168\.|10\.|172\.(1[6-9]|2\d|3[01])\.)/.test(a.address))?.address;
 if(!address)throw Error('请先连接私人 Wi-Fi。');
 const key=crypto.randomBytes(18).toString('hex');
 const app=createApp(path.join(__dirname,'phone-demo.json'));
 const server=http.createServer(pairing(app,key));
 const folder=fs.mkdtempSync(path.join(os.tmpdir(),'mixmatch-phone-'));
 const page=path.join(folder,'scan.html');
 process.on('exit',()=>fs.rmSync(folder,{recursive:true,force:true}));
 for(const event of ['SIGTERM','SIGINT'])process.on(event,()=>process.exit(0));
 const port=4320;
 server.listen(port,address,()=>{
  const code=qr(0,'M');code.addData('http://'+address+':'+port+'/join/'+key);code.make();
  fs.writeFileSync(page,'<!doctype html><meta charset="utf-8"><title>MixMatch · iPhone</title><body style="font:18px system-ui;text-align:center;background:#fffcf6;color:#103f35;margin:7vh auto"><h1>MixMatch</h1>'+code.createSvgTag({cellSize:7,margin:28})+'<h2>用 iPhone 相机扫码</h2><p>手机和 Mac 连同一个私人 Wi-Fi，点开 Safari。<br>仅首台设备可用。关闭终端或两小时后结束。<br>这是网页预览，手机记录与电脑分开保存。</p>',{mode:0o600});
  console.log('MixMatch · iPhone 等待扫码。按 Control+C 结束。');
  require('node:child_process').execFile('/usr/bin/open',[page]);
  setTimeout(()=>process.exit(0),7200000);
 });
}
