"""Local Chromium regression tests with mocked authenticated Supabase; no live account needed.
Run from repo root: python tests/course_browser.py (Python Playwright + Chromium required).
"""
import functools, http.server, threading, shutil, json
from playwright.sync_api import sync_playwright
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(http.server.SimpleHTTPRequestHandler,directory=str(ROOT)))
threading.Thread(target=server.serve_forever,daemon=True).start()
url=f'http://127.0.0.1:{server.server_port}/learning.html'
fixture={'xp':35,'done':['b0'],'days':['2026-12-01'],'known':[],'mistakes':{},'attempts':1,'correct':1,'bestXP':{'lesson:b0':35}}
mock=f"""
export function createClient(){{
 const user={{id:'fixture-user',email:'test@example.invalid'}};
 const key='fixture-cloud';
 if(!localStorage.getItem(key))localStorage.setItem(key,JSON.stringify({json.dumps(fixture)}));
 const c={{auth:{{getUser:async()=>({{data:{{user}}}}),getSession:async()=>({{data:{{session:{{user}}}}}}),onAuthStateChange:()=>({{}}),signOut:async()=>({{}})}},
 from(table){{return {{select(){{return this}},eq(){{return this}},async maybeSingle(){{return {{data:{{progress:JSON.parse(localStorage.getItem(key))}}}}}},async single(){{return {{data:{{content:{{STUDY_PLAN:[],MODEL_CONJUGATIONS:[],VERB_DICTIONARY:[],VOCABULARY:[],GRAMMAR_MODULES:[],DIALOGUES:[],DRILLS:[]}}}}}}}},async upsert(row){{localStorage.setItem(key,JSON.stringify(row.progress));return {{error:null}}}}}}}}}};
 return c;
}}
"""
with sync_playwright() as p:
    browser=p.chromium.launch(executable_path=shutil.which('chromium') or None,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':844})
    errors=[]
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.route('https://cdn.jsdelivr.net/**',lambda r:r.fulfill(status=200,content_type='application/javascript',headers={'Access-Control-Allow-Origin':'*'},body=mock))
    page.goto(url)
    page.get_by_role('heading',name='Finnish course · A0–B2').wait_for()
    info=page.evaluate("""()=>{let {chapters,questions}=SuomiCourseTest;return {levels:chapters.map(c=>c.level),ids:chapters.map(c=>c.id),questions:chapters.flatMap(questions),legacy:lessons.some(l=>l.id==='b0')}}""")
    assert len(set(info['ids']))==25 and all(info['levels'].count(l)==5 for l in ['A0','A1','A2','B1','B2'])
    assert len(info['questions'])==200 and len({q['id'] for q in info['questions']})==200
    assert all(q['answer'] and q['prompt'] and q['explain'] and ('options' not in q or len(q['options'])>=2 and q['answer'] in q['options']) for q in info['questions'])
    assert info['legacy']
    assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
    page.get_by_role('button',name='B1',exact=True).click()
    assert page.get_by_role('heading',name='Experience and the perfect tense').count()==1
    assert page.get_by_role('heading',name='Letters, sounds and length').count()==0
    page.get_by_role('button',name='A0',exact=True).click()
    page.get_by_role('button',name='Open chapter').first.click()
    page.get_by_role('heading',name='Letters, sounds and length').wait_for()
    page.locator('#course-writing').fill('My test response')
    page.get_by_role('button',name='Save response').click()
    page.get_by_role('button',name='Start chapter test').click()
    def attempt(n):
        for i in range(8):
            q=page.evaluate('session.qs[session.n]')
            if 'options' in q:
                answer=q['answer'] if i<n else next(x for x in q['options'] if x!=q['answer'])
                page.locator('#opts').get_by_role('button',name=answer,exact=True).click()
            else:
                page.locator('#answer').fill(q['answer'] if i<n else 'wrong')
            page.get_by_role('button',name='Check answer').click()
            page.get_by_role('button',name='Continue',exact=True).click()
        page.get_by_role('heading',name=f'{n} / 8').wait_for()
    attempt(6)
    assert page.evaluate('S.xp')==95
    assert page.evaluate("S.done.includes('b0') && S.done.includes('course-a0-sounds')")
    for n,expected in [(5,95),(8,115),(8,115)]:
        page.get_by_role('button',name='Review this chapter').click()
        page.get_by_role('button',name='Start chapter test').click()
        attempt(n)
        assert page.evaluate('S.xp')==expected
    page.wait_for_function("JSON.parse(localStorage.getItem('fixture-cloud')).xp===115")
    assert page.evaluate("JSON.parse(localStorage.getItem('fixture-cloud')).done.includes('course-a0-sounds')")
    page.reload()
    page.get_by_role('heading',name='Finnish course · A0–B2').wait_for()
    assert page.evaluate('S.xp')==115
    page.locator('[data-chapter="course-a0-sounds"]').click()
    assert page.locator('#course-writing').input_value()=='My test response'
    page.locator('[data-tab="Learn"]').click()
    assert page.get_by_role('button',name='Open structured A0–B2 course').count()==1
    page.locator('[data-tab="More"]').click()
    assert page.get_by_role('button',name='Cloud & Account').count()==1
    page.set_viewport_size({'width':1280,'height':800})
    page.locator('[data-tab="Course"]').click()
    assert page.evaluate('document.documentElement.scrollWidth <= innerWidth')
    assert not errors,errors
    browser.close()
server.shutdown()
print('PASS: 25 chapters / 200 questions; mobile and desktop layout; filters, draft, completion, lower/equal/better retry XP, mock cloud sync, reload, legacy navigation.')
