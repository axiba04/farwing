// Deterministic extraction of Kotlin wire declarations. Run from the repository root.
// No field numbers or wire names are inferred from naming conventions.
import fs from 'node:fs';
import path from 'node:path';
const root = 'ios/Packages/FarwingCore';
const source = 'android/core-protocol/src/main/kotlin/io/farwing/android/protocol';
const target = root + '/Sources/FarwingProtocol';
const read = p => fs.readFileSync(p, 'utf8').replace(/\r/g, '');
const write = (p, s) => { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, s); };
function block(s, start, open = '{', close = '}') {
  let depth = 0, quote = false, escape = false;
  for (let i = start; i < s.length; i++) {
    const c = s[i];
    if (quote) { if (escape) escape = false; else if (c === '\\') escape = true; else if (c === '"') quote = false; continue; }
    if (c === '"') { quote = true; continue; }
    if (c === open) depth++;
    if (c === close && --depth === 0) return { text: s.slice(start + 1, i), end: i + 1 };
    // Only decrement for the matching closing character.
    if (c !== close) depth += 0;
  }
  throw Error('Unbalanced source');
}
function split(s) {
  let level = 0, quoted = false, escaped = false, start = 0, out = [];
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (quoted) { if (escaped) escaped = false; else if(c === '\\') escaped = true; else if(c === '"') quoted = false; continue; }
    if(c === '"') { quoted = true; continue; }
    if ('(<[{'.includes(c)) level++;
    if (')>]}'.includes(c)) level--;
    if(c === ',' && !level) { out.push(s.slice(start,i).trim()); start = i + 1; }
  }
  out.push(s.slice(start).trim()); return out.filter(Boolean);
}
const lower = n => /^[A-Z0-9_]+$/.test(n) ? n.toLowerCase().replace(/_([a-z])/g, (_,c)=>c.toUpperCase()) : n[0].toLowerCase()+n.slice(1);
const ident = n => '`'+n.replace(/`/g,'')+'`';
const scalarTypes = { UInt:'UInt32', ULong:'UInt64', Int:'Int32', Long:'Int64', Boolean:'Bool', Float:'Float', Double:'Double', String:'String', ByteArray:'Foundation.Data' };
const models = [], unions = [], enums = [];
for (const name of fs.readdirSync(source+'/fpp').filter(n=>n.endsWith('Messages.kt'))) {
  const s = read(source+'/fpp/'+name);
  for (const m of s.matchAll(/^sealed interface (\w+) : ProtoMessage \{/gm)) {
    const body = block(s, m.index+m[0].length-1).text;
    const variants = [...body.matchAll(/data class (\w+)\(val value: ([^)]+)\)[\s\S]*?writer\.(\w+)\((\d+), value(?:, present = true)?\)/g)]
      .map(m=>({name:m[1],type:m[2].split('.').at(-1),wire:m[3],tag:+m[4]}));
    if (!variants.length) throw Error('Empty oneof '+m[1]);
    const last = body.match(/fields.lastOf\(([^)]+)\)/);
    if (!last || split(last[1]).map(Number).sort((a,b)=>a-b).join() !== variants.map(v=>v.tag).sort((a,b)=>a-b).join()) throw Error('oneof mismatch '+m[1]);
    for (const v of variants.filter(v=>v.wire==='message')) {
      if(!body.includes(`fields.message(${v.tag}, ${last[1]})`)) throw Error('oneof merge mismatch '+m[1]);
    }
    unions.push({name:m[1],variants,file:name});
  }
  for (const m of s.matchAll(/^data class (\w+)\(/gm)) {
    const ctor=block(s,m.index+m[0].length-1,'(',')');
    const body=block(s,s.indexOf('{',ctor.end)).text;
    const fields=split(ctor.text).map(v=>{
      const m=v.match(/^val (`?\w+`?): (.+?) = ([\s\S]+)$/); if(!m) throw Error('Property '+v);
      return {name:m[1].replace(/`/g,''),type:m[2],default:m[3]};
    });
    for (const f of fields) {
      const lines=body.split('\n').filter(l=>l.includes('writer.') && (new RegExp('\\b'+f.name+'\\b')).test(l));
      if (f.type.startsWith('Map<')) {
        const map=body.match(/writer.bytes\((\d+), entry.finish\(\)/); if(!map) throw Error('Map '+m[1]);
        f.wire='map'; f.tag=+map[1]; continue;
      }
      const call=lines.join('\n').match(/writer\.(\w+)\((\d+),/);
      if(call) { f.wire=call[1]; f.tag=+call[2]; }
      else if(body.includes(`${f.name}?.writeTo(writer)`)) f.wire='oneof';
      else throw Error('Unmapped property '+m[1]+'.'+f.name);
      if (f.tag && !body.includes(`fields.${f.wire.startsWith('packed')?f.wire:f.wire==='message'?'message':f.wire}(${f.tag})`) &&
          !body.includes(`fields.messages(${f.tag})`) && !body.includes(`fields.strings(${f.tag})`) &&
          !body.includes(`ProtoWire.Fields(bytes).${f.wire}(${f.tag})`)) throw Error('Decoder mismatch '+m[1]+'.'+f.name);
    }
    models.push({name:m[1],fields,file:name});
  }
  for(const m of s.matchAll(/^data object (\w+) : ProtoMessage/gm)) models.push({name:m[1],fields:[],file:name});
  for(const m of s.matchAll(/^enum class (\w+)\(val code: Int\) \{/gm)) {
    const body=block(s,m.index+m[0].length-1).text;
    enums.push({name:m[1],cases:[...body.matchAll(/\b([A-Z][A-Z_0-9]*)\((\d+)\)/g)].map(m=>({name:lower(m[1]),value:+m[2]})),file:name});
  }
}
function type(t) {
  if(t.endsWith('?')) return type(t.slice(0,-1))+'?';
  if(t.startsWith('List<')) return '['+type(t.slice(5,-1))+']';
  if(t==='Map<String, UInt>') return '[String: UInt32]';
  return scalarTypes[t]??('Fpp.'+t);
}
function def(f) {
  return ({'null':'nil','emptyList()':'[]','emptyMap()':'[:]','byteArrayOf()':'Foundation.Data()'})[f.default] ?? f.default.replace(/(\d)(uL|u|L|f)\b/g,'$1');
}
function decode(f) {
  const base=f.type.replace(/\?$/,'');
  if(f.wire==='oneof') return `try Fpp.${base}.read(fields)`;
  if(f.wire==='map') return `try decodeFeatureMap(fields.messages(${f.tag}))`;
  if(f.wire==='message') {
    if(f.type.startsWith('List<')) return `try fields.messages(${f.tag}).map(Fpp.${f.type.slice(5,-1)}.decode)`;
    return `try fields.message(${f.tag}).map(Fpp.${base}.decode)`;
  }
  if(f.type==='List<String>') return `try fields.strings(${f.tag})`;
  return `try fields.${f.wire}(${f.tag})`+(!f.type.endsWith('?')&&!f.type.startsWith('List<')?' ?? '+def(f):'');
}
for(const file of [...new Set(models.map(m=>m.file).concat(unions.map(u=>u.file)))]) {
 let s=`// Ported from android/core-protocol/.../fpp/${file}; regenerate with Tools/generate-wire.mjs.\nimport Foundation\n\npublic extension Fpp {\n`;
 for(const m of models.filter(m=>m.file===file)) {
   s+=`    struct ${m.name}: ProtoMessage {\n`;
   for(const f of m.fields) s+=`        public var ${ident(f.name)}: ${type(f.type)}\n`;
   s+=`        public init(${m.fields.map(f=>`${ident(f.name)}: ${type(f.type)} = ${def(f)}`).join(', ')}) {\n`;
   for(const f of m.fields) s+=`            self.${ident(f.name)} = ${ident(f.name)}\n`;
   s+='        }\n        public func write(to writer: inout ProtoWriter) {\n';
   for(const f of m.fields) {
     const n=ident(f.name);
     if(f.wire==='oneof') s+=`            ${n}?.write(to: &writer)\n`;
     else if(f.wire==='map') s+=`            for key in ${n}.keys.sorted() { var entry = ProtoWriter(); entry.string(1, key); entry.uint32(2, ${n}[key]!); writer.bytes(${f.tag}, entry.finish(), present: true) }\n`;
     else if(f.type.endsWith('?')) s+=`            if let value = ${n} { writer.${f.wire}(${f.tag}, value${f.wire==='message'?'':', present: true'}) }\n`;
     else if(f.type.startsWith('List<')&&!f.wire.startsWith('packed')) s+=`            for value in ${n} { writer.${f.wire}(${f.tag}, value${f.wire==='string'?', present: true':''}) }\n`;
     else s+=`            writer.${f.wire}(${f.tag}, ${n})\n`;
   }
   s+=`        }\n        public static func decode(_ data: Foundation.Data) throws -> Self {\n            ${m.fields.length?'let':'_ ='} ${m.fields.length?'fields = ':''}try ProtoFields(data)\n`;
   s+=`            return Self(${m.fields.map(f=>`${ident(f.name)}: ${decode(f)}`).join(',\n                ')})\n        }\n    }\n\n`;
 }
 for(const u of unions.filter(u=>u.file===file)) {
   s+=`    enum ${u.name}: ProtoMessage {\n`;
   for(const v of u.variants) s+=`        case ${ident(lower(v.name))}(${type(v.type)})\n`;
   s+='        public func write(to writer: inout ProtoWriter) {\n            switch self {\n';
   for(const v of u.variants) s+=`            case .${ident(lower(v.name))}(let value): writer.${v.wire}(${v.tag}, value${v.wire==='message'?'':', present: true'})\n`;
   s+=`            }\n        }\n        public static func decode(_ data: Foundation.Data) throws -> Self {\n            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing ${u.name} variant") }; return value\n        }\n        public static func read(_ fields: ProtoFields) throws -> Self? {\n            let tags = [${u.variants.map(v=>v.tag).join(', ')}]\n            switch fields.lastOf(tags) {\n`;
   for(const v of u.variants) s+=`            case ${v.tag}: return .${ident(lower(v.name))}(${v.wire==='message'?`try Fpp.${v.type}.decode(fields.message(${v.tag}, oneof: tags)!)`:`try fields.${v.wire}(${v.tag})!`})\n`;
   s+='            default: return nil\n            }\n        }\n    }\n\n';
 }
 for(const e of enums.filter(e=>e.file===file)) s+=`    enum ${e.name}: Int32, CaseIterable, Sendable {\n${e.cases.map(c=>`        case ${ident(c.name)} = ${c.value}`).join('\n')}\n    }\n\n`;
 s+='}\n';
 if(file==='HelloMessages.kt') s+='\nprivate func decodeFeatureMap(_ entries: [Foundation.Data]) throws -> [String: UInt32] {\n    var result: [String: UInt32] = [:]\n    for bytes in entries { let entry = try ProtoFields(bytes); result[try entry.string(1) ?? ""] = try entry.uint32(2) ?? 0 }\n    return result\n}\n';
 write(target+'/'+file.replace('.kt','.swift'),s);
}
write(root+'/Tools/wire-schema.json',JSON.stringify({models,unions,enums},null,2)+'\n');
console.log(`Verified and generated ${models.length} protobuf messages, ${unions.length} oneofs, ${enums.length} enums.`);

// JSON DTOs use explicit CodingKeys, Kotlin defaults and omission rules, never a case-conversion strategy.
const groups = [['api','ApiDtos','API'],['session','SessionDtos','SessionJSON'],['realtime','RealtimeDtos','RealtimeJSON'],['direct','DirectDtos','DirectJSON']];
const jsonModels=[], jsonEnums=[];
const symbols=new Map([['Platform','Platform'],['FriendRequestOutcome','API.FriendRequestOutcome']]);
for(const [dir,file,ns] of groups) {
 const s=read(`${source}/json/${dir}/${file}.kt`);
 for(const m of s.matchAll(/^(?:data )?class (\w+)\(/gm)) {
   const ctor=block(s,m.index+m[0].length-1,'(',')').text;
   const fields=split(ctor).map(v=>{
     const wire=v.match(/@SerialName\("([^"]+)"\)/)?.[1], required=v.includes('@Required');
     v=v.replace(/@SerialName\("[^"]+"\)\s*/g,'').replace(/@Required\s*/g,'');
     const m=v.match(/^val (`?\w+`?): (.+?)(?: = ([\s\S]+))?$/); if(!m)throw Error('JSON property '+v);
     return {name:m[1].replace(/`/g,''),wire:wire??m[1].replace(/`/g,''),type:m[2],default:m[3],required};
   });
   jsonModels.push({name:m[1],ns,file,fields}); symbols.set(ns+'.'+m[1],ns+'.'+m[1]);
 }
 for(const m of s.matchAll(/^enum class (\w+) \{/gm)) {
   const b=block(s,m.index+m[0].length-1).text;
   const cases=[...b.matchAll(/@SerialName\("([^"]+)"\) ([A-Z_0-9]+)/g)].map(m=>({name:lower(m[2]),wire:m[1]}));
   if(!cases.length) throw Error('JSON enum '+m[1]);
   jsonEnums.push({name:m[1],ns,file,cases}); symbols.set(ns+'.'+m[1],ns+'.'+m[1]);
 }
}
function jt(t,ns) {
 if(t.endsWith('?'))return jt(t.slice(0,-1),ns)+'?';
 if(t.startsWith('List<'))return '['+jt(t.slice(5,-1),ns)+']';
 if(t.startsWith('Map<')) { const [k,v]=split(t.slice(4,-1)); return '['+jt(k,ns)+': '+jt(v,ns)+']'; }
 if(t==='JsonElement') return 'JSONValue';
 if(t==='Int') return 'Int';
 if(scalarTypes[t])return scalarTypes[t];
 if(symbols.has(ns+'.'+t))return ns+'.'+t;
 if(symbols.has(t))return symbols.get(t);
 const found=[...symbols.values()].filter(v=>v.endsWith('.'+t));
 if(found.length!==1)throw Error('Ambiguous JSON type '+ns+'.'+t);
 return found[0];
}
function jd(f,ns) {
 if(f.default===undefined)return undefined;
 const v=f.default;
 if(v==='PROTOCOL_VERSION.toUInt()')return 'UInt32(PROTOCOL_VERSION)';
 if(v==='JsonNull')return '.null';
 if(/^\w+\.[A-Z_0-9]+$/.test(v)){const [t,c]=v.split('.');return jt(t,ns)+'.'+ident(lower(c));}
 if(/^\w+\(\)$/.test(v)&&!['emptyList()','emptyMap()'].includes(v))return jt(v.slice(0,-2),ns)+'()';
 return def(f);
}
for(const [dir,file,ns] of groups) {
 let s=`// Ported from android/core-protocol/.../json/${dir}/${file}.kt.\nimport Foundation\n\npublic enum ${ns} {\n`;
 if(ns==='API')s+='    public struct Empty: Codable, Equatable, Sendable { public init() {} }\n';
 for(const e of jsonEnums.filter(e=>e.ns===ns))s+=`    public enum ${e.name}: String, Codable, CaseIterable, Sendable {\n${e.cases.map(c=>`        case ${ident(c.name)} = "${c.wire}"`).join('\n')}\n    }\n`;
 for(const m of jsonModels.filter(m=>m.ns===ns)) {
   s+=`\n    public struct ${m.name}: Codable, Equatable, Sendable {\n`;
   for(const f of m.fields)s+=`        public var ${ident(f.name)}: ${jt(f.type,ns)}\n`;
   s+=`        public init(${m.fields.map(f=>`${ident(f.name)}: ${jt(f.type,ns)}`+(jd(f,ns)!==undefined?' = '+jd(f,ns):'')).join(', ')}) {\n`;
   for(const f of m.fields)s+=`            self.${ident(f.name)} = ${ident(f.name)}\n`;
   s+='        }\n        private enum CodingKeys: String, CodingKey {\n';
   for(const f of m.fields)s+=`            case ${ident(f.name)} = "${f.wire}"\n`;
   s+='        }\n        public init(from decoder: Swift.Decoder) throws {\n            let c = try decoder.container(keyedBy: CodingKeys.self)\n';
   for(const f of m.fields){const optional=f.type.endsWith('?'),d=jd(f,ns);const required=f.required || (!optional&&d===undefined);
     s+=`            ${ident(f.name)} = try c.${required?'decode':'decodeIfPresent'}(${jt(optional?f.type.slice(0,-1):f.type,ns)}.self, forKey: .${ident(f.name)})${!required&&!optional?' ?? '+d:''}\n`;
   }
   s+='        }\n        public func encode(to encoder: Swift.Encoder) throws {\n            var c = encoder.container(keyedBy: CodingKeys.self)\n            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true\n';
   for(const f of m.fields){const optional=f.type.endsWith('?'),d=jd(f,ns);const call=`try c.${optional?'encodeIfPresent':'encode'}(${ident(f.name)}, forKey: .${ident(f.name)})`;
     s+=`            ${!f.required&&d!==undefined&&!optional?`if defaults || ${ident(f.name)} != ${d} { ${call} }`:call}\n`;
   }
   s+='        }\n    }\n';
 }
 s+='}\n'; write(target+'/'+file+'.swift',s);
}
write(root+'/Tools/json-schema.json',JSON.stringify({models:jsonModels,enums:jsonEnums},null,2)+'\n');

// Wire constants are copied from their literal declarations, including feature versions elsewhere.
const constantsFiles=['Protocol.kt','fpp/FppConstants.kt',...groups.map(([d,f])=>`json/${d}/${f}.kt`)];
let constants='// Literal constants from Android Protocol.kt, FppConstants.kt and JSON DTO files.\nimport Foundation\n\n';
for(const file of constantsFiles){ const s=read(source+'/'+file);
 for(const m of s.matchAll(/^const val (\w+) = (.+)$/gm))constants+=`public let ${m[1]} = ${m[2]}\n`;
 for(const m of s.matchAll(/^object (\w+) \{/gm)){
   const b=block(s,m.index+m[0].length-1).text;
   const entries=[...b.matchAll(/const val (\w+) = (.+)/g)]; if(!entries.length)continue;
   constants+=`public enum ${m[1]} {\n`;
   for(const e of entries)constants+=`    public static let ${e[1]} = ${e[2]}\n`;
   for(const v of b.matchAll(/val (\w+) = listOf\(([^)]+)\)/g))constants+=`    public static let ${v[1]} = [${v[2]}]\n`;
   constants+='}\n';
 }
 for(const m of s.matchAll(/^enum class (\w+)\(val (code|wire): (Int|String)\) \{/gm)) {
   if(!['FrameType','ErrorCode'].includes(m[1]))continue;
   const b=block(s,m.index+m[0].length-1).text;
   constants+=`public enum ${m[1]}: ${m[3]==='String'?'String':'Int32'}, CaseIterable, Sendable {\n`;
   for(const c of b.matchAll(/\b([A-Z][A-Z_0-9]*)\((0x[0-9a-fA-F]+|\d+|"[^"]+")\)/g))constants+=`    case ${ident(lower(c[1]))} = ${c[2]}\n`;
   constants+='}\n';
 }
}
write(target+'/FppConstants.swift',constants);
console.log(`Verified and generated ${jsonModels.length} JSON DTOs and ${jsonEnums.length} wire enums.`);
