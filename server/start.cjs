// Single-person course demo. Serve the compiled Flutter app on the same origin.
const path = require('node:path');
const fs = require('node:fs');
const json = require('json-server');
function createApp(file = path.join(__dirname,'db.json')) {
  if (!fs.existsSync(file)) fs.copyFileSync(path.join(__dirname,'db.seed.json'), file);
  const app = json.create();
  const web = path.resolve(__dirname,'../build/web');
  app.use((req,res,next)=>{
    res.set('X-App','MixMatch');
    if (['http://localhost:4318','http://127.0.0.1:4318'].includes(req.headers.origin)) {
      res.set('Access-Control-Allow-Origin',req.headers.origin);
      res.set('Access-Control-Allow-Headers','Content-Type');
      res.set('Access-Control-Allow-Methods','GET, PATCH, POST, OPTIONS');
      if(req.method==='OPTIONS') return res.sendStatus(204);
    }
    next();
  });
  app.use(json.defaults({static:web, noCors:true, logger:require.main===module}));
  app.use(json.bodyParser);
  app.use((req,res,next) => {
    if (req.method === 'GET' && ['/recipes','/profile','/feedback'].includes(req.path)) {
      res.set('Cache-Control','no-store');
      return next();
    }
    if (!req.is('application/json')) return res.sendStatus(405);
    if (req.method === 'PATCH' && req.path === '/profile' &&
        Object.keys(req.body).every(k => ['taste','favorites'].includes(k))) return next();
    if (req.method === 'POST' && req.path === '/feedback' &&
        Number.isInteger(req.body.recipeId) && typeof req.body.memo==='string' &&
        [...req.body.memo].length<=300 && ['너무 달아요','너무 셔요','딱 좋아요','아쉬워요'].includes(req.body.rating)) return next();
    res.sendStatus(400);
  });
  app.use(json.router(file));
  return app;
}
module.exports = createApp;
if (require.main===module) {
  const port=Number(process.env.PORT || 4317), host=process.env.HOST || '127.0.0.1';
  createApp().listen(port,host,()=>console.log('MixMatch http://'+host+':'+port));
}
