#!/bin/sh
# Local, read-only review for the course. Run after committing and tagging.
set -eu
cd "$(dirname "$0")/.."
for file in AGENTS.md README.md docs/goal.md docs/menu.md docs/progress.md docs/store.png \
  docs/validation.md docs/ios-install.txt docs/audit.md docs/server-test.txt server/db.seed.json \
  docs/screenshots/loading.png docs/screenshots/error.png docs/screenshots/empty.png \
  docs/screenshots/01-home.png docs/screenshots/02-taste.png docs/screenshots/03-results.png \
  docs/screenshots/04-detail.png docs/screenshots/05-journal.png docs/screenshots/06-ethics.png \
  lib/config.dart lib/data/recipe_repository.dart lib/viewmodels/mix_match_view_model.dart \
  docs/screenshots/results-loading.png docs/screenshots/results-error.png docs/screenshots/honest.png \
  docs/screenshots/conflict.png docs/screenshots/form.png docs/screenshots/feedback-added.png \
  docs/screenshots/review-changed.png docs/screenshots/preference-changed.png docs/screenshots/api.png; do
  git ls-files --error-unmatch "$file" >/dev/null
  test -s "$file"
done
node <<'JS'
const git=(...args)=>require('node:child_process').execFileSync('git',args,{encoding:'utf8'}).trim();
const assert=require('node:assert/strict');
const history=git('log','--format=%an%x00%B%x1e').split('\x1e').filter(s=>s.trim());
// Check the project author, independent of the reviewer’s Git identity.
for(const row of history){
 const [author,body]=row.trim().split('\0');
 assert.equal(author,'ZHAO BODA','Unexpected project author: '+author);
 assert.match(body.trim().split('\n').at(-1),/^AI: (사용 안 함|.+ \/ .+ \/ .+ \/ .+)$/);
}
const read=file=>require('node:fs').readFileSync(file,'utf8');
assert.equal(read('docs/progress.md').match(/^- /gm)?.length,history.length);
assert.equal(read('README.md').match(/^## [1-7]\. /gm)?.length,7);
const seed=JSON.parse(read('server/db.seed.json'));
for (const field of ['favorites','feedback','makes']) assert.deepEqual(seed[field],[]);
assert.equal(seed.preferences.length,1);
for (const field of ['prefer','avoid','owned']) assert.deepEqual(seed.preferences[0][field],[]);
assert.equal(seed.recipes.length,seed.flavorProfiles.length);
assert.ok(seed.recipes.length>=100,'Expected the full recipe catalog');
const log=read('docs/server-test.txt');
const tests=Number(log.match(/\btests (\d+)/)?.[1]);
const passed=Number(log.match(/\bpass (\d+)/)?.[1]);
assert.ok(tests>=5 && tests===passed,'Refresh the server test log after all tests pass');
const tracked=git('ls-files').split('\n');
assert(!tracked.some(file=>/(^|\/)(\.env.*|\.native-route|db\.json.*|phone-.*\.json.*|.*\.(p12|mobileprovision))$/.test(file)));
assert.equal(git('rev-parse','refs/tags/v2.0^{commit}'),git('rev-parse','HEAD'),'v2.0 must point to the tested HEAD');
assert.equal(git('status','--porcelain'),'');
console.log(history.length+' commits checked. Files, progress, README, authors, AI lines, seed, exclusions and v2.0 OK.');
console.log('Manual review remains for device, interviews, topic approval, portfolio, recording and submission.');
JS
