import fs from 'node:fs';
const source=fs.readFileSync('android/core-network/src/main/kotlin/io/farwing/android/network/FarwingApiClient.kt','utf8').replace(/\r/g,'');
function argsAt(start){let depth=0,quoted=false;for(let i=start;i<source.length;i++){if(source[i]==='"'&&source[i-1]!=='\\')quoted=!quoted;if(quoted)continue;if(source[i]==='(')depth++;if(source[i]===')'&&!--depth)return {body:source.slice(start+1,i),end:i+1};}throw Error('parenthesis');}
function split(s){let depth=0,quoted=false,start=0,out=[];for(let i=0;i<s.length;i++){if(s[i]==='"'&&s[i-1]!=='\\')quoted=!quoted;if(quoted)continue;if('(<['.includes(s[i]))depth++;if(')>]'.includes(s[i]))depth--;if(s[i]===','&&!depth){out.push(s.slice(start,i).trim());start=i+1;}}out.push(s.slice(start).trim());return out.filter(Boolean);}
function type(t){if(t.endsWith('?'))return type(t.slice(0,-1))+'?';if(t.startsWith('List<'))return '['+type(t.slice(5,-1))+']';return ({String:'String',Long:'Int64',UInt:'UInt32',SavedKind:'SavedKind'})[t]??'API.'+t;}
let result='// REST method/path/body/query mappings extracted from Android FarwingApiClient.kt.\nimport Foundation\nimport FarwingProtocol\n\npublic extension FarwingApiClient {\n',count=0;
const methods=[];
for(const m of source.matchAll(/^    suspend fun (\w+)\(/gm)){
 const params=argsAt(m.index+m[0].length-1),tail=source.slice(params.end);
 const match=tail.match(/^: ([^=\n]+) =\s*json\(/);
 if(!match){if(!['serverInfo','initDevice','wallpaper','uploadWallpaper','wake'].includes(m[1]))throw Error('Unmapped API '+m[1]);continue;}
 const callStart=params.end+match[0].lastIndexOf('('),call=argsAt(callStart);
 const args=split(call.body),ps=split(params.body).map(p=>{const m=p.match(/(\w+): (\S+)(?: = (.+))?/);if(!m)throw Error(p);return {name:m[1],type:m[2],value:m[3]};});
 let values=[args[0],args[1]];
 for(const a of args.slice(2)){
   if(a.startsWith('encode('))values.push('bytes: try WireJson.encode('+a.slice(7,-1)+')');
   else if(a.startsWith('Auth.')||a.startsWith('auth = Auth.'))values.push('auth: .'+a.split('.').at(-1).toLowerCase());
   else if(a.startsWith('parts = listOf('))values.push('parts: ['+split(a.slice(15,-1)).map(v=>v.replace(/(\w+)\.toString\(\)/g,'String($1)').replace(/\.wire/g,'.rawValue').replace('SavedKind.FAVORITES','SavedKind.favorites')).join(', ')+']');
   else if(a.startsWith('query = mapOf('))values.push('query: ['+split(a.slice(14,-1)).map(v=>{const [key,param]=v.split(' to ');const p=ps.find(p=>p.name===param);return `(${key}, ${p.type==='String?'?param:param+'.map { String($0) }'})`;}).join(', ')+']');
   else if(a.startsWith('timeoutMs = '))values.push('timeoutMs: '+a.slice(12).replace(/(\d)L/g,'$1'));
   else throw Error('Unhandled API argument '+a);
 }
 result+=`    func ${m[1]}(${ps.map(p=>`${p.name}: ${type(p.type)}${p.value?' = '+p.value.replace('null','nil'):''}`).join(', ')}) async throws -> ${type(match[1])} {\n        try await json(${values.join(', ')})\n    }\n`;
 methods.push({name:m[1],source:call.body});count++;
}
result+='}\n';fs.writeFileSync('ios/Packages/FarwingCore/Sources/FarwingNetwork/FarwingApiEndpoints.swift',result);
fs.writeFileSync('ios/Packages/FarwingCore/Tools/api-endpoints.json',JSON.stringify(methods,null,2)+'\n');
console.log('Generated '+count+' REST endpoint methods from Android.');
