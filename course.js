/* Additive course integration; uses the authenticated legacy engine and its progress store. */
(()=>{
'use strict';
const levels=['A0','A1','A2','B1','B2'];
const names=['First steps','Everyday foundations','Independent everyday Finnish','Connected communication','Nuanced communication'];
const rows=window.SuomiCourse;
if(!Array.isArray(rows)||!rows.length)return;
const chapters=rows.map(([slug,level,title,goal,note,ne,pairs,dialogue,exercises,task,model])=>({id:'course-'+slug,level,title,goal,note,ne,pairs,dialogue,exercises,task,model,course:true}));
const byId=new Map(chapters.map(c=>[c.id,c]));
if(chapters.some(c=>lessons.some(l=>l.id===c.id)))return;
lessons.push(...chapters);
const originalQuestions=lessonQ,originalOpen=openLesson,originalRender=render,originalQuiz=quiz;
const make=(c,i,prompt,answer,options=[],explain='',audio='')=>({id:c.id+':'+i,prompt,answer,...(options.length?{options:[...new Set([answer,...options])]}:{}),explain,audio});
function questions(c){
 const [a,b,d,e]=c.pairs;
 const [l0,l1,l2,l3]=c.dialogue;
 const [rp,ra,ro]=window.SuomiReading[c.id.slice(7)];
 const words=l1[1].replace(/[.!?]+$/,'').split(' ');
 const distractors=c.pairs.map(p=>p[1]);
 return [
  ...c.exercises.map(([p,a,o,x],i)=>make(c,i,p,a,o,x)),
  make(c,2,'What does this mean? '+a[0],a[1],distractors.slice(1),a.join(' — '),a[0]),
  make(c,3,'Choose the Finnish equivalent: '+b[1],b[0],[a[0],d[0],e[0]],b.join(' — ')),
  make(c,4,c.dialogue.map(l=>l[0]+': '+l[1]).join(' | ')+' — '+rp,ra,ro,c.dialogue.map(l=>l[2]).join(' / ')),
  make(c,5,'Which line follows in the chapter dialogue? '+l2[1],l3[1],[l0[1],l1[1],l2[1]],l3[1]+' — '+l3[2]),
  make(c,6,'Restore the dialogue reply in Finnish: '+[...words].reverse().join(' / ')+' ('+l1[2]+')',l1[1],[],l1[1]+' — '+l1[2]),
  make(c,7,'Write the chapter phrase in Finnish: '+e[1],e[0],[],e.join(' — '))
 ];
}
lessonQ=function(l){return l.course?questions(l):originalQuestions(l)};
openLesson=function(l){if(l.course){go('Course');showChapter(l)}else originalOpen(l)};
let selectedLevel='All';
const root=()=>$('view');
const passed=c=>S.done.includes(c.id);
const best=c=>Number(S.bestXP?.['lesson:'+c.id]||0);
const writeKey=c=>'course-writing:'+c.id;
function list(){
 const completed=chapters.filter(passed).length;
 root().innerHTML='<div class="hero"><h1>Finnish course · A0–B2</h1><p>Learn a rule, explore a conversation, practise and apply it to your own life.</p><p><strong>'+completed+' / '+chapters.length+' chapters passed</strong></p><div class="bar"><span style="width:'+100*completed/chapters.length+'%"></span></div><div class="toolbar"><button id="course-next" class="primary">Continue course</button></div></div><div class="toolbar" id="course-levels"></div><div id="course-units"></div>';
 const selector=$('course-levels');
 for(const level of ['All',...levels]){
  const b=document.createElement('button');b.textContent=level;b.classList.toggle('selected',level===selectedLevel);b.setAttribute('aria-pressed',String(level===selectedLevel));b.onclick=()=>{selectedLevel=level;list()};selector.append(b);
 }
 $('course-next').onclick=()=>showChapter(chapters.find(c=>!passed(c))||chapters[0]);
 $('course-units').innerHTML=levels.filter(l=>selectedLevel==='All'||l===selectedLevel).map(l=>{
 const cs=chapters.filter(c=>c.level===l);
 return '<section><h2>'+l+' · '+names[levels.indexOf(l)]+'</h2><p class="muted">'+cs.filter(passed).length+' / '+cs.length+' passed</p><div class="grid">'+cs.map(c=>'<div class="card"><span class="tag">'+(passed(c)?'Passed':best(c)?'In progress':'Not started')+'</span><h3>'+E(c.title)+'</h3><p>'+E(c.goal)+'</p><p class="muted">Best: '+best(c)/10+' / 8</p><button data-chapter="'+E(c.id)+'">'+(passed(c)?'Review chapter':'Open chapter')+'</button></div>').join('')+'</div><button data-review="'+l+'">Mixed '+l+' review · no XP</button></section>';
 }).join('');
 root().querySelectorAll('[data-chapter]').forEach(b=>b.onclick=()=>showChapter(byId.get(b.dataset.chapter)));
 root().querySelectorAll('[data-review]').forEach(b=>b.onclick=()=>start(chapters.filter(c=>c.level===b.dataset.review).flatMap(c=>shuffle(questions(c)).slice(0,2)),'',b.dataset.review+' review'));
}
function showChapter(c){
 const idx=chapters.indexOf(c);
 root().innerHTML='<div class="path"><div class="toolbar"><button id="course-back">Course overview</button><span class="tag">'+E(c.level)+' · Chapter '+(idx+1)+' of '+chapters.length+'</span></div><h1>'+E(c.title)+'</h1><p>'+E(c.goal)+'</p><div class="card"><h2>1. Learn</h2><p>'+E(c.note)+'</p><details><summary>नेपालीमा व्याख्या</summary><p lang="ne">'+E(c.ne)+'</p></details><h3>Key phrases</h3>'+c.pairs.map((p,i)=>'<div class="line"><strong lang="fi">'+E(p[0])+'</strong><p>'+E(p[1])+'</p><button data-say="p'+i+'">Listen</button></div>').join('')+'</div><div class="card"><h2>2. Explore the dialogue</h2><p class="muted">Read or listen; reveal English when needed.</p>'+c.dialogue.map((l,i)=>'<div class="line"><small>Speaker '+E(l[0])+'</small><p lang="fi"><strong>'+E(l[1])+'</strong></p><button data-say="d'+i+'">Listen</button><details><summary>English</summary>'+E(l[2])+'</details></div>').join('')+'</div><div class="card"><h2>3. Apply it</h2><p>'+E(c.task)+'</p><label for="course-writing">Your own response (optional; practise aloud or write)</label><textarea rows="4" id="course-writing" lang="fi"></textarea><div class="toolbar"><button id="course-save">Save response</button><span id="course-status" role="status"></span></div><details><summary>Model response and self-check</summary><p lang="fi">'+E(c.model)+'</p><p>Check whether you addressed the situation, used the chapter structure and chose an appropriate register. Your response is not automatically graded.</p></details></div><div class="card"><h2>4. Test yourself</h2><p>Eight questions: grammar, meaning, dialogue, sentence order and written recall. Pass with at least 6 correct. Retakes award only improvement over your best score.</p><button class="primary" id="course-test">Start chapter test</button> <button id="course-listen">Listening practice · no XP</button><p id="course-audio-status" role="status"></p></div><div class="toolbar">'+(idx>0?'<button id="course-prev">Previous chapter</button>':'')+(idx<chapters.length-1?'<button id="course-forward">Next chapter</button>':'')+'</div></div>';
 $('course-back').onclick=list;
 $('course-writing').value=S.notes?.[writeKey(c)]||'';
 $('course-save').onclick=()=>{S.notes=S.notes||{};S.notes[writeKey(c)]=$('course-writing').value;save();$('course-status').textContent='Saved locally'};
 root().querySelectorAll('[data-say]').forEach(b=>b.onclick=()=>{const v=b.dataset.say;const i=Number(v.slice(1));speak(v[0]==='p'?c.pairs[i][0]:c.dialogue[i][1])});
 $('course-test').onclick=()=>start(questions(c),c.id,c.title);
 $('course-listen').onclick=()=>{
  if(!finnishVoices().length){$('course-audio-status').textContent='No Finnish device voice is available. You can still take the chapter test.';return}
  start(c.pairs.map(([fi,en],i)=>make(c,'listen-'+i,'Listen and type the Finnish phrase.',fi,[],en,fi)),'',c.title+' · Listening');
 };
 if($('course-prev'))$('course-prev').onclick=()=>showChapter(chapters[idx-1]);
 if($('course-forward'))$('course-forward').onclick=()=>showChapter(chapters[idx+1]);
}
quiz=function(){
 const s=session;
 originalQuiz();
 if(s&&s.n>=s.qs.length&&byId.has(s.id)){
  const box=root().querySelector('.card');
  const c=byId.get(s.id);
  if(!box)return;
  const b=document.createElement('button');b.textContent='Review this chapter';b.onclick=()=>showChapter(c);box.append(b);
  const next=chapters[chapters.indexOf(c)+1];
  if(next){const n=document.createElement('button');n.textContent='Next chapter';n.onclick=()=>showChapter(next);box.append(n)}
  const overview=document.createElement('button');overview.textContent='Course overview';overview.onclick=()=>go('Course');box.append(overview);
 }
};
tabs.push('Course');
const nav=document.createElement('button');nav.dataset.tab='Course';nav.textContent='Course';$('nav').prepend(nav);
render=function(){
 if(tab==='Course'){document.querySelector('[data-tab="More"]')?.classList.remove('active');list();return}
 originalRender();
 if(tab==='Learn'){
  const hero=root().querySelector('.hero');
  if(hero){const b=document.createElement('button');b.textContent='Open structured A0–B2 course';b.className='primary';b.style.margin='8px';b.onclick=()=>go('Course');hero.append(b)}
 }
};
window.SuomiCourseTest={chapters,questions}; // No user data exposed; used by regression tests.
go('Course');
})();
