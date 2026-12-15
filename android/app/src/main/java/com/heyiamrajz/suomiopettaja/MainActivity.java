package com.heyiamrajz.suomiopettaja;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.SharedPreferences;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.speech.tts.TextToSpeech;
import android.speech.tts.Voice;
import android.provider.Settings;
import android.text.TextWatcher;
import android.text.Editable;
import android.view.Gravity;
import android.view.View;
import android.view.inputmethod.InputMethodManager;
import android.content.Context;
import android.widget.*;
import org.json.*;
import java.util.*;
import java.io.*;
import java.text.SimpleDateFormat;

public final class MainActivity extends Activity {
    private static final int TEAL=0xff087C78, INK=0xff143B47, MIST=0xffE2F3F0, BG=0xffF3F8F7, WHITE=Color.WHITE, GREY=0xff567078;
    private static final String[] LEVELS={"A0","A1","A2","B1","B2"};
    private final List<JSONObject> chapters=new ArrayList<>();
    private final List<Q> all=new ArrayList<>();
    private SharedPreferences prefs;
    private LinearLayout root, body, bar;
    private ScrollView scroll;
    private TextToSpeech tts;
    private boolean voiceReady=false;
    private String screen="Course", level="A0", practiceLevel="A2", phraseSearch="";
    private boolean savedOnly=false;
    private JSONObject chapter;
    private List<Q> quiz=new ArrayList<>();
    private String quizTitle="", selected="", quizChapterId="";
    private int index=0, score=0, gain=0;
    private boolean checked=false, isCorrect=false, completed=false;
    private List<String> options=new ArrayList<>(), tiles=new ArrayList<>();
    private final List<Integer> picked=new ArrayList<>();
    private EditText answerField;
    private LinearLayout feedbackArea;
    private static final class Q {
        final String id, kind, prompt, answer, why, whyNe, audio, hint, chapterId;
        final List<String> options;
        Q(JSONObject j,String c) {
            id=j.optString("id");kind=j.optString("kind");prompt=j.optString("prompt");answer=j.optString("answer");
            why=j.optString("why");whyNe=j.optString("whyNe");audio=j.optString("audio");hint=j.optString("hint");chapterId=c;
            options=new ArrayList<>(); JSONArray arr=j.optJSONArray("options"); if(arr!=null)for(int i=0;i<arr.length();i++)options.add(arr.optString(i));
        }
    }
    @Override public void onCreate(Bundle b) {
        super.onCreate(b);
        prefs=getSharedPreferences("suomi_progress_v1",MODE_PRIVATE);
        try(InputStream in=getAssets().open("curriculum.json"); ByteArrayOutputStream data=new ByteArrayOutputStream()) {
            byte[] buf=new byte[4096];int n;while((n=in.read(buf))!=-1)data.write(buf,0,n);
            JSONArray rows=new JSONArray(data.toString("UTF-8"));
            for(int i=0;i<rows.length();i++){JSONObject c=rows.getJSONObject(i);chapters.add(c);all.addAll(questions(c));all.addAll(listening(c));}
        }catch(Exception e){Toast.makeText(this,"Unable to load course materials.",Toast.LENGTH_LONG).show();}
        tts=new TextToSpeech(this,status->runOnUiThread(()->{
            voiceReady=status==TextToSpeech.SUCCESS && selectVoice();
            if("Progress".equals(screen))showProgress();
        }));
        showCourse();
    }
    @Override protected void onDestroy(){if(tts!=null){tts.stop();tts.shutdown();}super.onDestroy();}
    private int dp(float v){return Math.round(v*getResources().getDisplayMetrics().density);}
    private GradientDrawable shape(int color,int radius){GradientDrawable d=new GradientDrawable();d.setColor(color);d.setCornerRadius(dp(radius));return d;}
    private TextView text(String value,int sp,int color,boolean bold){
        TextView t=new TextView(this);t.setText(value);t.setTextSize(sp);t.setTextColor(color);t.setLineSpacing(dp(2),1.05f);
        if(bold)t.setTypeface(Typeface.DEFAULT,Typeface.BOLD);return t;
    }
    private LinearLayout vertical(){LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.VERTICAL);return l;}
    private LinearLayout horizontal(){LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.HORIZONTAL);l.setGravity(Gravity.CENTER_VERTICAL);return l;}
    private void add(LinearLayout target,View child,int margin){
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,-2);lp.bottomMargin=dp(margin);target.addView(child,lp);
    }
    private void weight(LinearLayout target,View child){LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,-2,1);lp.setMargins(dp(2),0,dp(2),0);target.addView(child,lp);}
    private Button btn(String label, boolean primary, Runnable click){
        Button b=new Button(this);b.setAllCaps(false);b.setText(label);b.setTextSize(15);b.setTextColor(primary?WHITE:INK);b.setTypeface(Typeface.DEFAULT,Typeface.BOLD);
        b.setMinHeight(dp(48));b.setPadding(dp(13),dp(10),dp(13),dp(10));b.setBackground(shape(primary?TEAL:MIST,14));b.setOnClickListener(v->click.run());return b;
    }
    private LinearLayout card(LinearLayout target){LinearLayout l=vertical();l.setBackground(shape(WHITE,20));l.setPadding(dp(16),dp(16),dp(16),dp(16));add(target,l,13);return l;}
    private void base(String title,boolean navigation){
        root=vertical();root.setBackgroundColor(BG);
        LinearLayout head=horizontal();head.setPadding(dp(16),dp(12),dp(16),dp(12));head.setBackgroundColor(INK);
        ImageView logo=new ImageView(this);logo.setImageResource(R.drawable.app_icon);logo.setContentDescription("Suomi Opettaja logo");head.addView(logo,new LinearLayout.LayoutParams(dp(42),dp(42)));
        TextView h=text("  "+title,20,WHITE,true);head.addView(h,new LinearLayout.LayoutParams(0,-2,1));root.addView(head,new LinearLayout.LayoutParams(-1,-2));
        scroll=new ScrollView(this);scroll.setFillViewport(true);body=vertical();body.setPadding(dp(16),dp(16),dp(16),dp(24));scroll.addView(body);root.addView(scroll,new LinearLayout.LayoutParams(-1,0,1));
        if(navigation){
            bar=horizontal();bar.setPadding(dp(5),dp(7),dp(5),dp(7));bar.setBackgroundColor(WHITE);
            String[] labels={"Course","Practice","Words","Progress"};
            Runnable[] routes={this::showCourse,this::showPractice,this::showWords,this::showProgress};
            for(int i=0;i<labels.length;i++){Button b=btn(labels[i],labels[i].equals(screen),routes[i]);b.setTextSize(12);b.setPadding(dp(4),dp(7),dp(4),dp(7));weight(bar,b);}root.addView(bar);
        }
        setContentView(root);
    }
    private Set<String> set(String key){return new HashSet<>(prefs.getStringSet(key,Collections.emptySet()));}
    private void putSet(String key,Set<String> values){prefs.edit().putStringSet(key,new HashSet<>(values)).apply();}
    private int best(String id){return prefs.getInt("best:"+id,0);}
    private int xp(){int result=0;for(JSONObject c:chapters)result+=best(c.optString("id"))*10;return result;}
    private boolean passed(JSONObject c){return set("passed").contains(c.optString("id"));}
    private JSONObject find(String id){for(JSONObject c:chapters)if(id.equals(c.optString("id")))return c;return null;}
    private List<Q> questions(JSONObject c){List<Q> list=new ArrayList<>();JSONArray a=c.optJSONArray("questions");if(a!=null)for(int i=0;i<a.length();i++){JSONObject j=a.optJSONObject(i);if(j!=null)list.add(new Q(j,c.optString("id")));}return list;}
    private List<Q> listening(JSONObject c){
        List<Q> list=new ArrayList<>();JSONArray a=c.optJSONArray("pairs");if(a==null)return list;
        for(int i=0;i<a.length();i++){JSONObject p=a.optJSONObject(i);if(p==null)continue;try{
            JSONObject q=new JSONObject();q.put("id",c.optString("id")+":listen:"+i);q.put("kind","listen");q.put("prompt","Listen and type the Finnish phrase.");
            q.put("answer",p.optString("fi"));q.put("why",p.optString("en"));q.put("whyNe","सुनेको फिनिस वाक्य सही अक्षर र शब्दक्रममा लेख्नुहोस्। सही रूप: "+p.optString("fi"));q.put("audio",p.optString("fi"));q.put("hint",p.optString("en"));
            list.add(new Q(q,c.optString("id")));
        }catch(JSONException ignored){}}
        return list;
    }
    private boolean selectVoice(){
        if(tts==null)return false;
        try{
            Set<Voice> voices=tts.getVoices(); if(voices==null)return false;
            String selectedVoice=prefs.getString("voice","");
            Voice bestVoice=null;
            for(Voice v:voices)if(v.getLocale().getLanguage().equals("fi")&&!v.isNetworkConnectionRequired()){
                if(v.getName().equals(selectedVoice)){bestVoice=v;break;}
                if(bestVoice==null||v.getQuality()>bestVoice.getQuality())bestVoice=v;
            }
            if(bestVoice==null)return false;
            return tts.setVoice(bestVoice)==TextToSpeech.SUCCESS;
        }catch(Exception e){return false;}
    }
    private void say(String s){
        voiceReady=selectVoice();
        if(!voiceReady){new AlertDialog.Builder(this).setTitle("Finnish voice unavailable").setMessage("Install an offline Finnish voice in Android text-to-speech settings. You can continue all non-listening exercises without audio.").setPositiveButton("Audio settings",(d,w)->openTtsSettings()).setNegativeButton("Close",null).show();return;}
        tts.setSpeechRate(prefs.getFloat("rate",0.9f));tts.speak(s,TextToSpeech.QUEUE_FLUSH,null,"suomi-"+System.currentTimeMillis());
    }
    private void openTtsSettings(){try{startActivity(new Intent("com.android.settings.TTS_SETTINGS"));}catch(Exception e){startActivity(new Intent(Settings.ACTION_SETTINGS));}}
    private void levels(LinearLayout target,String active,java.util.function.Consumer<String> action){LinearLayout row=horizontal();for(String l:LEVELS){Button b=btn(l,l.equals(active),()->action.accept(l));b.setTextSize(13);b.setPadding(dp(3),dp(6),dp(3),dp(6));weight(row,b);}add(target,row,15);}
    private void showCourse(){
        screen="Course";base("Suomi Opettaja",true);
        LinearLayout hero=vertical();hero.setBackground(shape(INK,24));hero.setPadding(dp(22),dp(22),dp(22),dp(22));add(body,hero,18);
        add(hero,text("SUOMEA JOKA PÄIVÄ",12,0xffA2E3D0,true),8);
        add(hero,text("Your Finnish journey",30,WHITE,true),8);add(hero,text("नेपालीमा बुझ्दै, फिनिस सिकौँ।",17,WHITE,false),15);
        add(hero,text(xp()+" XP   •   "+set("passed").size()+"/"+chapters.size()+" chapters",16,WHITE,true),8);
        ProgressBar progress=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);progress.setMax(Math.max(1,chapters.size()));progress.setProgress(set("passed").size());add(hero,progress,0);
        if(chapters.isEmpty()){add(body,text("Course content is missing.",17,GREY,false),10);return;}
        JSONObject next=chapters.get(0);for(JSONObject c:chapters)if(!passed(c)){next=c;break;}final JSONObject continueTo=next;
        add(body,btn("Continue · "+continueTo.optString("title"),true,()->showChapter(continueTo)),16);
        levels(body,level,l->{level=l;showCourse();});add(body,text(level+" • Learning chapters",22,INK,true),10);
        for(JSONObject c:chapters)if(level.equals(c.optString("level"))){
            LinearLayout panel=card(body);add(panel,text(passed(c)?"✓ PASSED":"CHAPTER",12,TEAL,true),4);add(panel,text(c.optString("title"),20,INK,true),6);add(panel,text(c.optString("goal"),15,GREY,false),8);
            add(panel,text("Best "+best(c.optString("id"))+"/8",13,TEAL,true),8);add(panel,btn(passed(c)?"Review chapter":"Open chapter",false,()->showChapter(c)),0);
        }
    }
    private void showChapter(JSONObject c){
        chapter=c;screen="Chapter";base("Chapter",false);add(body,btn("← Learning path",false,this::showCourse),12);
        add(body,text(c.optString("level")+" • "+c.optString("levelNe"),13,TEAL,true),4);add(body,text(c.optString("title"),28,INK,true),7);add(body,text(c.optString("goal"),16,GREY,false),15);
        LinearLayout p=card(body);add(p,text("नियम बुझ्नुहोस् · Learn",19,TEAL,true),7);add(p,text(c.optString("ruleNe"),17,INK,false),10);add(p,text(c.optString("rule"),15,GREY,false),0);
        p=card(body);add(p,text("Key phrases · शब्द र वाक्य",19,INK,true),10);
        JSONArray a=c.optJSONArray("pairs");if(a!=null)for(int i=0;i<a.length();i++){
            JSONObject row=a.optJSONObject(i);if(row==null)continue;String fi=row.optString("fi"),en=row.optString("en");String key=c.optString("id")+":p:"+i;
            add(p,text(fi,18,INK,true),3);add(p,text(en,15,GREY,false),5);LinearLayout actions=horizontal();weight(actions,btn("Listen",false,()->say(fi)));
            Button fav=btn(set("faves").contains(key)?"★ Saved":"☆ Save",false,()->{});fav.setOnClickListener(v->{Set<String> s=set("faves");if(!s.add(key))s.remove(key);putSet("faves",s);fav.setText(s.contains(key)?"★ Saved":"☆ Save");});weight(actions,fav);add(p,actions,12);
        }
        p=card(body);add(p,text("Conversation · संवाद",19,INK,true),10);JSONArray d=c.optJSONArray("dialogue");
        if(d!=null)for(int i=0;i<d.length();i++){JSONObject row=d.optJSONObject(i);if(row==null)continue;String fi=row.optString("fi");
            LinearLayout bubble=vertical();bubble.setBackground(shape(MIST,14));bubble.setPadding(dp(12),dp(11),dp(12),dp(11));add(p,bubble,10);
            add(bubble,text("Speaker "+row.optString("speaker"),12,TEAL,true),4);add(bubble,text(fi,18,INK,true),4);add(bubble,text(row.optString("en"),14,GREY,false),6);add(bubble,btn("Listen",false,()->say(fi)),0);
        }
        p=card(body);add(p,text("Try it yourself · आफैँ लेख्नुहोस्",19,INK,true),8);add(p,text(c.optString("task"),16,INK,false),8);
        EditText draft=new EditText(this);draft.setHint("Kirjoita suomeksi…");draft.setMinLines(3);draft.setText(prefs.getString("draft:"+c.optString("id"),""));add(p,draft,8);
        add(p,btn("Save response",false,()->{prefs.edit().putString("draft:"+c.optString("id"),draft.getText().toString()).apply();Toast.makeText(this,"Saved locally",Toast.LENGTH_SHORT).show();}),8);
        add(p,btn("Model answer",false,()->new AlertDialog.Builder(this).setTitle("Self-check · आफैँ जाँच्नुहोस्").setMessage(c.optString("model")+"\n\nनियम, शब्दक्रम र क्रियाको रूप मिलेको छ कि हेर्नुहोस्।").setPositiveButton("OK",null).show()),0);
        add(body,btn("Start interactive lesson",true,()->startQuiz(c.optString("title"),questions(c),c.optString("id"))),10);
        add(body,btn("Listening & dictation",false,()->{if(selectVoice())startQuiz("Listening",listening(c),"");else say("");}),0);
    }
    private void startQuiz(String title,List<Q> data,String id){
        if(data.isEmpty()){Toast.makeText(this,"No questions available yet.",Toast.LENGTH_SHORT).show();return;}
        quizTitle=title;quizChapterId=id;quiz=new ArrayList<>(data);index=score=gain=0;completed=false;prepareQuestion();showQuestion();
    }
    private void prepareQuestion(){
        Q q=quiz.get(index);checked=false;isCorrect=false;selected="";picked.clear();options=new ArrayList<>(new LinkedHashSet<>(q.options));if(!options.contains(q.answer))options.add(q.answer);Collections.shuffle(options);
        tiles=new ArrayList<>(Arrays.asList(q.answer.split("\\s+")));Collections.shuffle(tiles);
        if(q.kind.equals("listen"))say(q.audio);
    }
    private String currentAnswer(){Q q=quiz.get(index);if(q.kind.equals("choice"))return selected;if(q.kind.equals("order")){List<String> w=new ArrayList<>();for(int i:picked)w.add(tiles.get(i));return String.join(" ",w);}return answerField==null?selected:answerField.getText().toString();}
    private void showQuestion(){
        screen="Quiz";base(quizTitle,false);Q q=quiz.get(index);answerField=null;add(body,btn("← Exit exercise",false,this::confirmExit),12);
        add(body,text((index+1)+" / "+quiz.size()+"  •  "+score+" correct",16,TEAL,true),7);
        ProgressBar prog=new ProgressBar(this,null,android.R.attr.progressBarStyleHorizontal);prog.setMax(quiz.size());prog.setProgress(index+(checked?1:0));add(body,prog,13);
        String kind=q.kind.equals("choice")?"SELECT • बहुविकल्प":q.kind.equals("order")?"WORD ORDER • शब्दक्रम":q.kind.equals("listen")?"DICTATION • सुनेर लेख्नुहोस्":"WRITE • लेख्नुहोस्";
        add(body,text(kind,13,TEAL,true),6);add(body,text(q.prompt,24,INK,true),10);
        String instruction=q.kind.equals("choice")?"अर्थ वा व्याकरणअनुसार सही उत्तर छान्नुहोस्।":q.kind.equals("order")?"शब्दहरू थिचेर सही क्रम मिलाउनुहोस्।":q.kind.equals("listen")?"आवाज सुन्नुहोस् र फिनिसमा लेख्नुहोस्।":"आफ्नो किबोर्डबाट फिनिस उत्तर लेख्नुहोस्।";
        add(body,text(instruction,15,GREY,false),12);
        if(!q.audio.isEmpty())add(body,btn("🔊 Listen",false,()->say(q.audio)),10);
        if(q.kind.equals("choice")){
            List<Button> choices=new ArrayList<>();
            for(String option:options){Button b=btn(option,selected.equals(option),()->{});b.setEnabled(!checked);b.setOnClickListener(v->{selected=option;for(Button x:choices){boolean active=x.getText().toString().equals(selected);x.setTextColor(active?WHITE:INK);x.setBackground(shape(active?TEAL:MIST,14));}});choices.add(b);add(body,b,9);}
        }else if(q.kind.equals("order")){
            LinearLayout panel=card(body);TextView built=text(currentAnswer().isEmpty()?"Tap words to build your sentence":currentAnswer(),20,INK,true);add(panel,built,10);
            List<Button> buttons=new ArrayList<>();Button undo=btn("Undo / हटाउनुहोस्",false,()->{
                if(picked.size()>0){int i=picked.remove(picked.size()-1);buttons.get(i).setEnabled(true);buttons.get(i).setAlpha(1);built.setText(currentAnswer().isEmpty()?"Tap words to build your sentence":currentAnswer());}
            });undo.setEnabled(!checked);add(panel,undo,0);
            for(int i=0;i<tiles.size();i+=2){LinearLayout row=horizontal();for(int j=i;j<Math.min(i+2,tiles.size());j++){int k=j;Button b=btn(tiles.get(k),false,()->{});b.setEnabled(!checked&&!picked.contains(k));b.setAlpha(picked.contains(k)?0.35f:1f);b.setOnClickListener(v->{picked.add(k);b.setEnabled(false);b.setAlpha(0.35f);built.setText(currentAnswer());});buttons.add(b);weight(row,b);}if(i+1==tiles.size())weight(row,new View(this));add(body,row,8);}
        }else{
            answerField=new EditText(this);answerField.setTextSize(20);answerField.setHint("Kirjoita suomeksi…");answerField.setInputType(android.text.InputType.TYPE_CLASS_TEXT|android.text.InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);answerField.setText(selected);answerField.setEnabled(!checked);add(body,answerField,12);
        }
        if(!q.hint.isEmpty())add(body,btn("Hint · सङ्केत",false,()->new AlertDialog.Builder(this).setTitle("Hint").setMessage(q.hint).setPositiveButton("OK",null).show()),9);
        if(!checked)add(body,btn("Check answer · जाँच गर्नुहोस्",true,()->check(q)),12);
        else{
            LinearLayout panel=card(body);add(panel,text(isCorrect?"✓ सही! · Correct":"अझ अभ्यास गरौँ · Not quite",20,isCorrect?TEAL:0xffA14F13,true),8);
            add(panel,text(q.answer,22,INK,true),8);add(panel,text(q.whyNe,17,INK,false),9);
            JSONObject c=find(q.chapterId);if(c!=null){add(panel,text("व्याकरणको नियम",13,TEAL,true),3);add(panel,text(c.optString("ruleNe"),16,INK,false),8);}
            add(panel,text(q.why,14,GREY,false),8);if(!q.audio.isEmpty()||!q.kind.equals("choice"))add(panel,btn("Listen to correct phrase",false,()->say(q.audio.isEmpty()?q.answer:q.audio)),0);
            add(body,btn(index==quiz.size()-1?"See result":"Continue",true,()->{if(index+1==quiz.size()){showResult();}else{index++;prepareQuestion();showQuestion();}}),10);
            scroll.post(()->scroll.smoothScrollTo(0,panel.getTop()));
        }
    }
    private void check(Q q){
        if(checked)return;String value=currentAnswer();if(value.trim().isEmpty()){Toast.makeText(this,"Select or enter an answer first.",Toast.LENGTH_SHORT).show();return;}
        selected=value;isCorrect=StudyRules.correct(value,q.answer);if(isCorrect)score++;checked=true;record(q,isCorrect);
        if(index+1==quiz.size()&&!quizChapterId.isEmpty()&&!completed){
            completed=true;int old=best(quizChapterId);gain=StudyRules.xpGain(old,score,quiz.size());
            prefs.edit().putInt("best:"+quizChapterId,StudyRules.best(old,score,quiz.size())).apply();
            if(StudyRules.passed(score,quiz.size())){Set<String> s=set("passed");s.add(quizChapterId);putSet("passed",s);}
        }
        InputMethodManager keyboard=(InputMethodManager)getSystemService(Context.INPUT_METHOD_SERVICE);if(getCurrentFocus()!=null&&keyboard!=null)keyboard.hideSoftInputFromWindow(getCurrentFocus().getWindowToken(),0);showQuestion();
    }
    private void record(Q q,boolean ok){
        Set<String> mistakes=set("mistakes"), seen=set("seen"),days=set("days");if(ok)mistakes.remove(q.id);else mistakes.add(q.id);seen.add(q.id);
        days.add(new SimpleDateFormat("yyyy-MM-dd",Locale.ROOT).format(new Date()));int interval=StudyRules.nextInterval(prefs.getInt("interval:"+q.id,0),ok);
        prefs.edit().putStringSet("mistakes",mistakes).putStringSet("seen",seen).putStringSet("days",days)
            .putInt("answers",prefs.getInt("answers",0)+1).putInt("correct",prefs.getInt("correct",0)+(ok?1:0))
            .putInt("interval:"+q.id,interval).putLong("due:"+q.id,System.currentTimeMillis()+(ok?interval*86400000L:300000L)).apply();
    }
    private void showResult(){
        screen="Result";base("Session complete",false);LinearLayout p=card(body);add(p,text("अभ्यास सकियो!",32,TEAL,true),12);add(p,text(score+" / "+quiz.size(),46,INK,true),10);
        add(p,text(quizChapterId.isEmpty()?"Review practice · no additional XP":"+"+gain+" XP · Personal best",20,TEAL,true),10);
        if(!quizChapterId.isEmpty())add(p,text(StudyRules.passed(score,quiz.size())?"यो अध्याय पास भयो।":"नियम फेरि पढेर प्रयास गर्नुहोस्।",17,INK,false),10);
        add(p,btn("Try again · फेरि प्रयास",false,()->startQuiz(quizTitle,quiz,quizChapterId)),9);add(p,btn("Return to learning",true,()->{JSONObject c=find(quizChapterId);if(c!=null)showChapter(c);else showPractice();}),0);
    }
    private void confirmExit(){new AlertDialog.Builder(this).setTitle("Leave this exercise?").setMessage("Answered questions are saved for review. XP is awarded after finishing a scored chapter.").setPositiveButton("Leave",(d,w)->{JSONObject c=find(quizChapterId);if(c!=null)showChapter(c);else showPractice();}).setNegativeButton("Keep studying",null).show();}
    private List<Q> due(){
        Set<String> seen=set("seen"),mistakes=set("mistakes");List<Q> out=new ArrayList<>();for(Q q:all)if((mistakes.contains(q.id)||(seen.contains(q.id)&&prefs.getLong("due:"+q.id,Long.MAX_VALUE)<=System.currentTimeMillis()))&&(!q.kind.equals("listen")||voiceReady))out.add(q);return out;
    }
    private void practice(String title,List<Q> list){List<Q> copy=new ArrayList<>(list);Collections.shuffle(copy);startQuiz(title,copy.subList(0,Math.min(12,copy.size())),"");}
    private void showPractice(){
        screen="Practice";voiceReady=selectVoice();base("Practice",true);add(body,text("अभ्यास र दोहोर्‍याइ",27,INK,true),10);
        LinearLayout p=card(body);List<Q> due=due();add(p,text("Smart review",21,INK,true),6);add(p,text(due.size()+" questions to review. गल्ती भएका वा दोहोर्‍याउने समय पुगेका प्रश्नहरू।",16,GREY,false),10);Button review=btn("Review now",true,()->practice("Smart review",due));review.setEnabled(!due.isEmpty());add(p,review,0);
        p=card(body);add(p,text("Choose your focus",20,INK,true),10);levels(p,practiceLevel,l->{practiceLevel=l;showPractice();});
        List<Q> mixed=new ArrayList<>(),grammar=new ArrayList<>(),order=new ArrayList<>(),listen=new ArrayList<>();
        for(JSONObject c:chapters)if(practiceLevel.equals(c.optString("level"))){for(Q q:questions(c)){mixed.add(q);if(q.id.endsWith(":0")||q.id.endsWith(":1"))grammar.add(q);if(q.kind.equals("order"))order.add(q);}listen.addAll(listening(c));}
        add(p,btn("Mixed practice",true,()->practice("Mixed "+practiceLevel,mixed)),8);add(p,btn("Grammar drills",false,()->practice("Grammar "+practiceLevel,grammar)),8);add(p,btn("Sentence building",false,()->practice("Word order "+practiceLevel,order)),8);add(p,btn("Listening",false,()->{if(selectVoice())practice("Listening "+practiceLevel,listen);else say("");}),0);
        p=card(body);add(p,text("Grammar reference · व्याकरण",20,INK,true),10);
        for(JSONObject c:chapters)if(practiceLevel.equals(c.optString("level")))add(p,btn(c.optString("title"),false,()->new AlertDialog.Builder(this).setTitle(c.optString("title")).setMessage(c.optString("ruleNe")+"\n\n"+c.optString("rule")).setPositiveButton("OK",null).show()),8);
    }
    private void showWords(){
        screen="Words";base("Phrasebook",true);add(body,text("Find and save phrases",22,INK,true),8);
        EditText search=new EditText(this);search.setSingleLine(true);search.setHint("Search Finnish or English");search.setText(phraseSearch);add(body,search,10);
        CheckBox saved=new CheckBox(this);saved.setText("Saved phrases only");saved.setChecked(savedOnly);add(body,saved,10);
        LinearLayout list=vertical();add(body,list,0);drawWords(list);
        search.addTextChangedListener(new TextWatcher(){public void beforeTextChanged(CharSequence s,int st,int c,int a){} public void onTextChanged(CharSequence s,int st,int before,int count){phraseSearch=s.toString();drawWords(list);}public void afterTextChanged(Editable e){}});
        saved.setOnCheckedChangeListener((b,v)->{savedOnly=v;drawWords(list);});
    }
    private void drawWords(LinearLayout list){
        list.removeAllViews();String needle=phraseSearch.toLowerCase(Locale.ROOT).trim();Set<String> favourites=set("faves");int count=0;
        for(JSONObject c:chapters){JSONArray a=c.optJSONArray("pairs");if(a==null)continue;for(int i=0;i<a.length();i++){JSONObject p=a.optJSONObject(i);if(p==null)continue;String fi=p.optString("fi"),en=p.optString("en"),key=c.optString("id")+":p:"+i;
            if((savedOnly&&!favourites.contains(key))||!(fi+" "+en).toLowerCase(Locale.ROOT).contains(needle))continue;count++;
            LinearLayout row=card(list);add(row,text(c.optString("level"),12,TEAL,true),3);add(row,text(fi,19,INK,true),3);add(row,text(en,15,GREY,false),8);
            LinearLayout actions=horizontal();weight(actions,btn("Listen",false,()->say(fi)));weight(actions,btn(favourites.contains(key)?"★ Saved":"☆ Save",false,()->{Set<String> s=set("faves");if(!s.add(key))s.remove(key);putSet("faves",s);drawWords(list);}));add(row,actions,0);
        }}if(count==0)add(list,text("No matching phrases.",16,GREY,false),0);
    }
    private void showProgress(){
        screen="Progress";voiceReady=selectVoice();base("Progress & settings",true);
        LinearLayout p=card(body);add(p,text("Learning progress · प्रगति",22,INK,true),8);add(p,text(xp()+" XP",37,TEAL,true),12);
        int answered=prefs.getInt("answers",0);add(p,text("Completed chapters: "+set("passed").size()+"/"+chapters.size()+"\nStudy days: "+set("days").size()+"\nAccuracy: "+(answered==0?"—":100*prefs.getInt("correct",0)/answered+"%")+"\nMistakes to revisit: "+set("mistakes").size(),17,INK,false),0);
        p=card(body);add(p,text("Finnish voice · उच्चारण",20,INK,true),8);add(p,text(voiceReady?"Offline Finnish voice available.":"No offline Finnish voice detected. Install one in Android text-to-speech settings.",16,GREY,false),10);
        if(tts!=null){try{Set<Voice> v=tts.getVoices();if(v!=null){List<Voice> fi=new ArrayList<>();for(Voice x:v)if(x.getLocale().getLanguage().equals("fi")&&!x.isNetworkConnectionRequired())fi.add(x);fi.sort(Comparator.comparing(Voice::getName));if(!fi.isEmpty())add(p,btn("Choose Finnish voice",false,()->{
            String[] names=new String[fi.size()+1];names[0]="Best available";for(int i=0;i<fi.size();i++)names[i+1]=fi.get(i).getName();new AlertDialog.Builder(this).setTitle("Finnish voice").setItems(names,(d,w)->{prefs.edit().putString("voice",w==0?"":fi.get(w-1).getName()).apply();selectVoice();showProgress();}).show();
        }),8);}}catch(Exception ignored){}}
        add(p,text("Speech speed",16,INK,true),5);SeekBar speed=new SeekBar(this);speed.setMax(10);speed.setProgress(Math.round((prefs.getFloat("rate",0.9f)-0.5f)*10));speed.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){public void onProgressChanged(SeekBar s,int v,boolean user){if(user)prefs.edit().putFloat("rate",0.5f+v/10f).apply();}public void onStartTrackingTouch(SeekBar s){}public void onStopTrackingTouch(SeekBar s){}});add(p,speed,10);
        add(p,btn("Test pronunciation",true,()->say("Hyvää huomenta! Tänään harjoittelemme suomen kieltä.")),8);add(p,btn("Android voice settings",false,this::openTtsSettings),8);add(p,btn("Refresh voices",false,this::showProgress),0);
        p=card(body);add(p,text("Privacy & offline",19,INK,true),8);add(p,text("No account, paid API, tracking or internet permission. Device-local progress is independent of the website. Uninstalling may remove progress. Finnish system voice quality depends on your installed offline voice.",15,GREY,false),0);
    }
    @Override public void onBackPressed(){
        if("Quiz".equals(screen)){confirmExit();return;}
        if("Result".equals(screen)){JSONObject c=find(quizChapterId);if(c!=null)showChapter(c);else showPractice();return;}
        if(!"Course".equals(screen)){showCourse();return;}super.onBackPressed();
    }
}
