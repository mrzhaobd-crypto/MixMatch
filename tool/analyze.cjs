// Flutter 3.47의 LSP는 한글 경로에서 메시지 길이를 잘못 계산할 수 있다.
// 같은 Dart 소스와 잠금 파일만 임시 경로에 복사한다. 분석 경고는 무시하지 않는다.
const {spawnSync} = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const root = path.resolve(__dirname, '..');
function run(args, cwd) {
  const p = spawnSync('flutter', args, {cwd, stdio: 'inherit'});
  if (p.error) throw p.error;
  if (p.status !== 0) process.exitCode = p.status || 1;
  return p.status === 0;
}
if (/^[\x00-\x7F]+$/.test(root)) {
  run(['analyze','--no-pub'],root);
} else {
  const temp = fs.mkdtempSync(path.join(os.tmpdir(),'mixmatch-analyze-'));
  try {
    for (const entry of ['lib','test','tool','assets','pubspec.lock','pubspec.yaml','analysis_options.yaml']) {
      fs.cpSync(path.join(root,entry),path.join(temp,entry),{recursive:true});
    }
    if (run(['pub','get','--offline','--enforce-lockfile'],temp)) {
      run(['analyze','--no-pub'],temp);
    }
  } finally {
    fs.rmSync(temp,{recursive:true});
  }
}
