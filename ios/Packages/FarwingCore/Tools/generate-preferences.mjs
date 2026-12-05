import fs from 'node:fs';
const base='android/app/src/main/kotlin/io/farwing/android/data/';
const out='ios/Packages/FarwingCore/Sources/FarwingProtocol/';
const text=fs.readFileSync(base+'AppPreferences.kt','utf8');
const translate=t=>({UInt:'UInt32',Long:'Int64',Boolean:'Bool',Quality:'SessionJSON.Quality',Codec:'SessionJSON.Codec',Me:'API.Me'})[t]??t;
function type(t){if(t.endsWith('?'))return type(t.slice(0,-1))+'?';if(t.startsWith('List<'))return '['+type(t.slice(5,-1))+']';if(t.startsWith('Map<'))return '['+t.slice(4,-1).split(',').map(v=>type(v.trim())).join(': ')+']';return translate(t);}
function value(v){if(v===undefined)return undefined;return v.replace(/\bnull\b/g,'nil').replace(/emptyList\(\)/g,'[]').replace(/emptyMap\(\)/g,'[:]').replace(/(\d)(uL|u|L|f)\b/g,'$1').replace(/Quality\.([A-Z_]+)/g,(_,n)=>'SessionJSON.Quality.'+n.toLowerCase()).replace('InputMode.DIRECT_TOUCH.name','"DIRECT_TOUCH"').replace('ToolbarVisibility.GLOBAL_HIDE','ToolbarVisibility.globalHide');}
function generate(name,source=text,extra=[]) {
 const start=source.indexOf('data class '+name+'(');if(start<0)throw Error(name);
 let i=source.indexOf('(',start)+1,depth=1,end=i;
 for(;end<source.length;end++){if(source[end]==='(')depth++;if(source[end]===')'&&!--depth)break;}
 const args=source.slice(i,end).replace(/\r/g,'');
 const fields=args.trim().replace(/,$/,'').split(/,\s*(?=val\s)/).map(arg=>{
   const m=arg.trim().match(/^val (\w+): (.+?)(?: = (.+))?$/s);
   if(!m)throw Error('Unparsed preference '+name+': '+arg);
   return {name:m[1],type:type(m[2].trim()),value:value(m[3])};
 });
 if(!fields.length)throw Error('no fields '+name);
 fields.push(...extra);
 let s=`public struct ${name}: Codable, Equatable, Sendable {\n`;
 for(const f of fields)s+=`    public var ${f.name}: ${f.type}\n`;
 s+=`    public init(${fields.map(f=>f.name+': '+f.type+(f.value===undefined?'':' = '+f.value)).join(', ')}) {\n`;
 for(const f of fields)s+=`        self.${f.name} = ${f.name}\n`;
 s+='    }\n    private enum CodingKeys: String, CodingKey { case '+fields.map(f=>f.name).join(', ')+' }\n';
 s+='    public init(from decoder: Decoder) throws {\n        let c = try decoder.container(keyedBy: CodingKeys.self)\n';
 for(const f of fields){const opt=f.type.endsWith('?'),def=f.value!==undefined; s+=`        ${f.name} = try c.${opt||def?'decodeIfPresent':'decode'}(${opt?f.type.slice(0,-1):f.type}.self, forKey: .${f.name})${def&&!opt?' ?? '+f.value:''}\n`;}
 s+='    }\n}\n\n';return s;
}
let s='// Fields/defaults ported from Android data/AppPreferences.kt.\nimport Foundation\n\n';
for(const name of ['ServerConfiguration','Credentials','KnownLanHost','RemotePreferences','AppPreferences'])s+=generate(name,text,name==='AppPreferences'?[{name:'deviceDisplayOrder',type:'[String]',value:'[]'}]:[]);
fs.writeFileSync(out+'AppPreferences.swift',s);
let device=fs.readFileSync(base+'DeviceDisplayPreference.kt','utf8');
fs.writeFileSync(out+'DeviceDisplayPreference.swift','import Foundation\n\n'+generate('DeviceDisplayPreference',device)+generate('EffectiveDisplayPreference',device));
const hid=fs.readFileSync('android/core-protocol/src/main/kotlin/io/farwing/android/protocol/input/HidKeyMap.kt','utf8');
let map='// Literal scan/usage pairs ported from Android HidKeyMap.kt.\nimport Foundation\n\npublic enum HidKeyMap {\n';
for(const m of hid.matchAll(/const val (\w+) = (0x[\da-f]+)(u?)/g))map+=`    public static let ${m[1]}: ${m[3]?'UInt32':'Int'} = ${m[2]}\n`;
map+='    public static func keyboard(_ id: Int) -> UInt32 { UInt32(truncatingIfNeeded: (KEYBOARD_PAGE << 16) | id) }\n    public static func consumer(_ id: Int) -> UInt32 { UInt32(truncatingIfNeeded: (CONSUMER_PAGE << 16) | id) }\n';
for(const name of ['windowsScans','androidSpecial']){
const b=hid.slice(hid.indexOf('private val '+name+' = mapOf(')).split('\n    )')[0];
const entries=[...b.matchAll(/(0x[\da-f]+|\d+) to (keyboard|consumer)\((0x[\da-f]+)\)/g)];
map+=`    static let ${name}: [Int: UInt32] = [\n${entries.map(m=>`        ${m[1]}: ${m[2]}(${m[3]})`).join(',\n')}\n    ]\n`;
}
map+='}\n';fs.writeFileSync(out+'HidKeyMap.swift',map);
console.log('Generated preference fields/defaults and complete HID scan tables from Android.');
