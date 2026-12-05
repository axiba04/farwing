// Swift requires named initializer arguments to retain declaration order.
import fs from 'node:fs';import path from 'node:path';import {fileURLToPath} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const wire=JSON.parse(fs.readFileSync(path.join(root,'Tools/wire-schema.json'))),json=JSON.parse(fs.readFileSync(path.join(root,'Tools/json-schema.json')));
const fields=new Map([...wire.models.map(m=>['Fpp.'+m.name,m.fields.map(f=>f.name)]),...json.models.map(m=>[m.ns+'.'+m.name,m.fields.map(f=>f.name)])]);
function walk(dir){return fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>e.isDirectory()?(['.build','build','.swiftpm','node_modules'].includes(e.name)?[]:walk(path.join(dir,e.name))):e.name.endsWith('.swift')?[path.join(dir,e.name)]:[]);}
let calls=0,errors=0;
for(const file of walk(process.argv[2] ? path.resolve(process.argv[2]) : root)){
    const text=fs.readFileSync(file,'utf8');
    for(const match of text.matchAll(/\b(Fpp|API|SessionJSON|RealtimeJSON|DirectJSON)\.(\w+)\s*\(/g)){
        const name=match[1]+'.'+match[2],expected=fields.get(name);if(!expected)continue;
        const start=match.index+match[0].length;let depth=0,string=false,escape=false,args=[],last=start;
        for(let i=start;i<text.length;i++){
            const c=text[i];if(string){if(escape){escape=false;continue;}if(c==='\\'){escape=true;continue;}if(c==='"')string=false;continue;}
            if(c==='"'){string=true;continue;}
            if('([{'.includes(c))depth++;
            if(')]}'.includes(c)){if(c===')'&&depth===0){if(text.slice(last,i).trim())args.push(text.slice(last,i));break;}depth--;}
            if(c===','&&depth===0){args.push(text.slice(last,i));last=i+1;}
        }
        let previous=-1;
        for(const arg of args){const label=arg.trim().match(/^`?(\w+)`?\s*:/)?.[1];const index=expected.indexOf(label);if(index<0||index<=previous){console.log(`${path.relative(root,file)}:${text.slice(0,match.index).split('\n').length}: ${name} argument ${label} invalid/order; expected ${expected.join(',')}`);errors++;}previous=index;}
        calls++;
    }
}
console.log(`${calls} explicitly named DTO/message constructor calls checked; ${errors} label/order findings.`);process.exitCode=errors?1:0;
