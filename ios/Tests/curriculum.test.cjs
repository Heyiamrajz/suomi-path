const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const {execFileSync}=require('node:child_process');
const path=require('node:path');
test('offline curriculum and Nepali feedback',()=>{
 execFileSync(process.execPath,[path.join(__dirname,'..','generate-curriculum.cjs')]);
 const rows=JSON.parse(fs.readFileSync(path.join(__dirname,'..','SuomiOpettaja','curriculum.json')));
 assert.equal(rows.length,25);
 const ids=new Set();
 for(const c of rows){
  assert.match(c.ruleNe,/[\u0900-\u097f]/);
  assert.equal(c.pairs.length,4); assert.equal(c.dialogue.length,4);
  assert.equal(c.questions.length,8);
  for(const q of c.questions){assert.ok(!ids.has(q.id));ids.add(q.id);assert.ok(q.answer && q.prompt);assert.match(q.whyNe,/[\u0900-\u097f]/);if(q.kind==='choice')assert.ok(q.options.length>=2&&!q.options.includes(q.answer))}
 }
 assert.equal(ids.size,200);
 for(const l of ['A0','A1','A2','B1','B2'])assert.equal(rows.filter(c=>c.level===l).length,5);
});
