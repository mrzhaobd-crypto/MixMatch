const createApp = require('./start.cjs');
console.log('Starting MixMatch');
const address = 'http://127.0.0.1:4317';
createApp().listen(4317,'127.0.0.1',()=>console.log('MixMatch ready',address))
  .on('error',async error=>{
    try {
      if(error.code!=='EADDRINUSE') throw error;
      const response=await fetch(address+'/recipes');
      if(response.headers.get('X-App')!=='MixMatch') throw error;
      console.log('MixMatch ready (existing)',address);
      setInterval(()=>{},60000);
    } catch(e) { console.error('ERROR: '+e.message); process.exit(1); }
  });
