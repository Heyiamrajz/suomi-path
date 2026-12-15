/* Generate native offline curriculum from the website's original material. */
const fs=require('node:fs'),vm=require('node:vm'),path=require('node:path');
const ctx={window:{}};vm.runInNewContext(fs.readFileSync(path.join(__dirname,'..','course-content.js'),'utf8'),ctx);
const extra={
'a0-sounds':['uu लामो स्वर भएकाले tuuli को अर्थ हावा हुन्छ। tuli भनेको आगो हो।','matto मा दुईवटा t चाहिन्छ। एउटा t भएको mato भनेको जुका हो।'],
'a0-greet':['धन्यवादको जवाफमा Ole hyvä (स्वागत छ) भनिन्छ।','paljon भनेको धेरै हो, त्यसैले Kiitos paljon = धेरै धन्यवाद।'],
'a0-identity':['minä सँग olla को रूप olen हुन्छ।','sinä (तिमी) सँग olet हुन्छ, on होइन।'],
'a0-numbers':['kolme = तीन, neljä = चार, viisi = पाँच।','नौलाई yhdeksän भनिन्छ। अन्त्यमा ä राख्नुहोस्।'],
'a0-help':['hitaammin = अझ बिस्तारै। Voitko = के तपाईं सक्नुहुन्छ?','minä को नकारात्मक क्रिया en हो, ei होइन।'],
'a1-routine':['me (हामी) सँग क्रियाको अन्त्य -mme हुन्छ: menemme।','minä सँग herään मा -n अन्त्य हुन्छ।'],
'a1-shop':['एकभन्दा ठूलो संख्या तीनपछि एकवचन partitive banaania आउँछ।','अनिश्चित मात्राको दूधको लागि maito → maitoa हुन्छ।'],
'a1-location':['कहाँबाट (mistä) आउँदै हुनुहुन्छ? koulu → koulusta।','कहाँतिर (mihin) जाँदै हुनुहुन्छ? kirjasto → kirjastoon।'],
'a1-negative':['hän (ऊ) को नकारात्मक क्रिया ei हो।','asut मा -ko जोडेर प्रश्न बनाइन्छ: Asutko täällä?'],
'a1-family':['ऊसँग केही छ भन्न Hänellä on प्रयोग हुन्छ।','नकारात्मक स्वामित्वमा pyörä → pyörää (partitive) हुन्छ।'],
'a2-past':['eilen (हिजो) ले भूतकाल जनाउँछ; mennä → menin।','भूतकालको नकारात्मकमा en + mennyt प्रयोग हुन्छ।'],
'a2-shifts':['Voisitko मा conditional -isi- भएकाले अनुरोध विनम्र हुन्छ।','koska ले कारण बताउँछ: किनभने।'],
'a2-object':['नकारात्मक वस्तु partitive हुन्छ: paita → paitaa।','पूरै स्याउ खाएको हुँदा total object: omena → omenan।'],
'a2-travel':['कति समय लाग्छ भनेर सोध्दा Kuinka kauan प्रयोग हुन्छ।','आठ बजे = kello kahdeksan।'],
'a2-compare':['halpa = सस्तो, halvempi = अझ सस्तो। तुलना गर्न -mpi प्रयोग हुन्छ।','kuin ले दुई वस्तुबीच तुलना जोड्छ।'],
'b1-perfect':['olen + asunut ले विगतदेखि वर्तमानसम्मको अनुभव व्यक्त गर्छ।','en ole पछि past participle saanut आउँछ, sain होइन।'],
'b1-passive':['काम गर्ने व्यक्ति नतोकिएकाले tarkistetaan (passive) प्रयोग हुन्छ।','ei syödä नकारात्मक passive हो।'],
'b1-rections':['pitää (मन पराउनु) पछि -sta/-stä अर्थात् elative चाहिन्छ।','luottaa (विश्वास गर्नु) ले illative माग्छ: ystävään।'],
'b1-opinion':['vaikka ले विपरीत अवस्था हुँदाहुँदै भएको कुरा जनाउँछ।','siksi भनेको त्यसैले हो र परिणाम बताउँछ।'],
'b1-spoken':['mä oon बोलचाल हो; मानक लेखाइमा minä olen हुन्छ।','mulla को मानक रूप minulla हो।'],
'b2-precision':['saattaa ले सम्भावना जनाउँछ, निश्चित दाबी गर्दैन।','ei välttämättä = आवश्यक रूपमा होइन / पक्कै होइन।'],
'b2-participles':['tehty भनेको गरिसकिएको हो; passive past participle।','työskentelevä ले अहिले काम गरिरहेको व्यक्तिलाई वर्णन गर्छ।'],
'b2-necessity':['täytyy सँग व्यक्ति genitive मा हुन्छ: meidän।','kannattaa पछि infinitive kuunnella आउँछ।'],
'b2-argument':['Tästä huolimatta = यसका बाबजुद पनि; विपरीत अर्थ जोड्छ।','Näin ollen = फलस्वरूप, त्यसैले; निष्कर्ष दिन्छ।'],
'b2-report':['milloin = कहिले; अप्रत्यक्ष समय प्रश्नमा प्रयोग हुन्छ।','selvityksen mukaan = अध्ययन/प्रतिवेदनको अनुसार।']
};
const levelNe={A0:'सुरुआती',A1:'आधारभूत',A2:'दैनिक प्रयोग',B1:'स्वतन्त्र संवाद',B2:'उन्नत संवाद'};
const rows=ctx.window.SuomiCourse.map(([id,level,title,goal,rule,ruleNe,pairs,dialogue,exercises,task,model])=>{
 const [a,b,d,e]=pairs,[l0,l1,l2,l3]=dialogue;
 const [rp,ra,ro]=ctx.window.SuomiReading[id];
 const make=(i,kind,prompt,answer,options,why,whyNe,audio='',hint='')=>({id:id+':'+i,kind,prompt,answer,options,why,whyNe,audio,hint});
 const questions=[
 ...exercises.map(([p,a,o,x],i)=>make(i,o.length?'choice':'type',p,a,o,x,extra[id][i])),
 make(2,'choice','What does this mean? '+a[0],a[1],[b[1],d[1],e[1]],a.join(' — '),'यो फिनिस वाक्यको अर्थ छान्नुहोस्: '+a.join(' — '),a[0]),
 make(3,'choice','Choose the Finnish equivalent: '+b[1],b[0],[a[0],d[0],e[0]],b.join(' — '),'अर्थ मिल्ने फिनिस अभिव्यक्ति '+b[0]+' हो।'),
 make(4,'choice',dialogue.map(l=>l[0]+': '+l[1]).join('\n')+'\n\n'+rp,ra,ro,dialogue.map(l=>l[2]).join(' / '),'संवाद फेरि ध्यान दिएर पढ्नुहोस्। सही उत्तर: '+ra),
 make(5,'choice','Which line follows in the chapter dialogue? '+l2[1],l3[1],[l0[1],l1[1],l2[1]],l3[1]+' — '+l3[2],'अघिल्लो प्रश्नसँग मिल्ने संवादको जवाफ: '+l3[1]+' — '+l3[2]),
 make(6,'order','Arrange the Finnish words: '+l1[2],l1[1],[],l1[1]+' — '+l1[2],'सही शब्दक्रम: '+l1[1]+'। व्यक्तिको क्रियारूप र वाक्यको क्रम हेर्नुहोस्।'),
 make(7,'type','Write in Finnish: '+e[1],e[0],[],e.join(' — '),'यो अर्थ व्यक्त गर्न सिकाइएको फिनिस रूप: '+e[0]+'।')
 ];
 return {id,level,levelNe:levelNe[level],title,goal,rule,ruleNe,pairs:pairs.map(([fi,en])=>({fi,en})),dialogue:dialogue.map(([speaker,fi,en])=>({speaker,fi,en})),questions,task,model};
});
fs.writeFileSync(path.join(__dirname,'SuomiOpettaja','curriculum.json'),JSON.stringify(rows,null,2)+'\n');
