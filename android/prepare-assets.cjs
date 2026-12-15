const fs=require('node:fs'),path=require('node:path'),cp=require('node:child_process');
const root=path.join(__dirname,'..');
cp.execFileSync(process.execPath,[path.join(root,'ios','generate-curriculum.cjs')]);
cp.execFileSync(process.execPath,[path.join(root,'ios','generate-icon.cjs')]);
const app=path.join(__dirname,'app','src','main');
fs.mkdirSync(path.join(app,'assets'),{recursive:true});
fs.mkdirSync(path.join(app,'res','drawable-nodpi'),{recursive:true});
fs.copyFileSync(path.join(root,'ios','SuomiOpettaja','curriculum.json'),path.join(app,'assets','curriculum.json'));
fs.copyFileSync(path.join(root,'ios','SuomiOpettaja','Assets.xcassets','AppIcon.appiconset','AppIcon.png'),path.join(app,'res','drawable-nodpi','app_icon.png'));
