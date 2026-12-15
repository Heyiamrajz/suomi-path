/* Node regression test of the actual engine and course integration in a minimal DOM.
 * Run: node --test tests/course.test.cjs. Browser layout and live auth are not covered. */
const {test}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const path=require('node:path');
const read=f=>fs.readFileSync(path.join(__dirname,'..',f),'utf8');
test('course content, legacy compatibility, completion, retry rewards and local saves',()=>{
 const nodes=new Map();
 class Element {
  constructor(){this.children=[];this.dataset={};this.style={};this.value='';this.classList={toggle(){},remove(){},add(){}};this._html=''}
  set innerHTML(v){this._html=v;this.children=[];for(const m of v.matchAll(/\bid="([^"]+)"/g))nodes.set(m[1],new Element())}
  get innerHTML(){return this._html}
  append(...v){this.children.push(...v)}
  prepend(...v){this.children.unshift(...v)}
  before(){}
  querySelector(){return new Element()}
  querySelectorAll(){return []}
  setAttribute(){}
  click(){this.onclick?.()}
 }
 const fixture={xp:35,done:['b0'],days:['2026-12-01'],known:[],mistakes:{},attempts:1,correct:1,bestXP:{'lesson:b0':35}};
 const key='suomipath-user-fixture';
 const local=new Map([[key,JSON.stringify(fixture)]]);
 const doc={getElementById(id){if(!nodes.has(id))nodes.set(id,new Element());return nodes.get(id)},querySelectorAll(){return []},querySelector(){return new Element()},createElement(){return new Element()}};
 const ctx=vm.createContext({document:doc,console,localStorage:{getItem:k=>local.get(k)||null,setItem:(k,v)=>local.set(k,v)},learningUserId:'fixture',authenticatedCurriculum:{STUDY_PLAN:[],MODEL_CONJUGATIONS:[],VERB_DICTIONARY:[],VOCABULARY:[],GRAMMAR_MODULES:[],DIALOGUES:[],DRILLS:[]},queueProgressSync(){ctx.syncs++},syncs:0});
 ctx.window=ctx;
 const run=s=>vm.runInContext(s,ctx);
 const source=read('learning.html').match(/<script type="text\/plain" id="learningEngine">([\s\S]*?)<\/script>/)[1];
 run(source);
 const original=run('lessons.length');
 run(read('course-content.js'));
 run(read('course.js'));
 assert.equal(run('lessons.length'),original+25);
 assert.equal(run('tab'),'Course');
 assert.equal(run('S.xp'),35);
 const chapters=ctx.SuomiCourseTest.chapters,q=chapters.flatMap(ctx.SuomiCourseTest.questions);
 assert.equal(new Set(chapters.map(c=>c.id)).size,25);
 for(const l of ['A0','A1','A2','B1','B2'])assert.equal(chapters.filter(c=>c.level===l).length,5);
 assert.equal(q.length,200);
 assert.equal(new Set(q.map(v=>v.id)).size,200);
 for(const x of q){assert.ok(x.prompt&&x.answer&&x.explain);if(x.options){assert.ok(x.options.includes(x.answer));assert.ok(x.options.length>=2);assert.equal(x.options.length,new Set(x.options).size)}}
 // Drive the real quiz check handlers and completion path.
 function attempt(n){
  run("start(lessonQ(lessons.find(l=>l.id==='course-a0-sounds')),'course-a0-sounds','Letters')");
  for(let i=0;i<8;i++){
   const x=run('session.qs[session.n]');
   const answer=i<n?x.answer:x.options?.find(a=>a!==x.answer)||'wrong';
   if(x.options){const b=doc.getElementById('opts').children.find(b=>b.textContent===answer);assert.ok(b);b.click()}
   else doc.getElementById('answer').value=answer;
   doc.getElementById('check').click();
   doc.getElementById('check').click();
  }
  assert.equal(run('session.correct'),n);
 }
 for(const [n,xp] of [[6,95],[5,95],[8,115],[8,115]]){attempt(n);assert.equal(run('S.xp'),xp)}
 const saved=JSON.parse(local.get(key));
 assert.equal(saved.xp,115);
 assert.deepEqual(saved.done,['b0','course-a0-sounds']);
 assert.equal(saved.bestXP['lesson:course-a0-sounds'],80);
 assert.equal(saved.bestXP['lesson:b0'],35);
 assert.equal(local.get(key+'-dirty'),'1');assert.ok(ctx.syncs>0);
 run("openLesson(lessons.find(l=>l.id==='course-a0-sounds'))");
 doc.getElementById('course-writing').value='Own response';
 doc.getElementById('course-save').click();
 assert.equal(JSON.parse(local.get(key)).notes['course-writing:course-a0-sounds'],'Own response');
 run("go('Learn')");
 assert.ok(doc.getElementById('view').innerHTML.includes('Learn Finnish'));
});
