// Golden fixtures use an independent Node protobuf encoder and Android-extracted schemas.
import fs from 'node:fs';
const base='ios/Packages/FarwingCore/', schema=JSON.parse(fs.readFileSync(base+'Tools/wire-schema.json'));
const models=new Map(schema.models.map(m=>[m.name,m])), unions=new Map(schema.unions.map(m=>[m.name,m]));
const lower=s=>s[0].toLowerCase()+s.slice(1), cat=(...b)=>Buffer.concat(b), hex=b=>b.toString('hex');
const varint=n=>{n=BigInt.asUintN(64,BigInt(n));const b=[];while(n>=128n){b.push(Number(n&127n)|128);n>>=7n;}b.push(Number(n));return Buffer.from(b);};
const len=(tag,b)=>cat(varint(BigInt(tag)*8n+2n),varint(b.length),b);
function scalar(type){
    const table={UInt:['4000000001',4000000001n],Int:['-123',-123n],ULong:['18446744073709551614',18446744073709551614n],Long:['-9007199254740993',-9007199254740993n],Float:['0.25',0.25],Double:['-0.125',-0.125],Boolean:['true',true],String:['"设备🙂"','设备🙂'],ByteArray:['Data([0,255,1])',Buffer.from([0,255,1])]};
    if(table[type])return {expr:table[type][0],value:table[type][1]};
    if(unions.has(type))return variant(type,unions.get(type).variants[0]);
    if(models.has(type))return model(type);
    throw Error('Unknown proto type '+type);
}
function fieldValue(f){
    if(f.wire==='map')return {expr:'["z":2,"a":1]',value:{z:2,a:1}};
    const type=f.type.replace(/\?$/,'');
    if(type.startsWith('List<')){const v=scalar(type.slice(5,-1));return {expr:`[${v.expr}]`,value:[v.value]};}
    return scalar(type);
}
function fieldBytes(f,value){
    if(f.wire==='oneof')return value;
    if(f.wire==='map')return cat(...Object.keys(value).sort().map(k=>len(f.tag,cat(len(1,Buffer.from(k)),cat(varint(16),varint(value[k]))))));
    if(f.wire.startsWith('packed'))return len(f.tag,cat(...value.map(varint)));
    if(f.type?.startsWith('List<'))return cat(...value.map(v=>fieldBytes({...f,type:f.type.slice(5,-1)},v)));
    let tag=BigInt(f.tag)*8n;
    switch(f.wire){
    case 'string':return len(f.tag,Buffer.from(value));case 'bytes':case 'message':return len(f.tag,value);
    case 'float':{const b=Buffer.alloc(4);b.writeFloatLE(value);return cat(varint(tag+5n),b);}
    case 'double':{const b=Buffer.alloc(8);b.writeDoubleLE(value);return cat(varint(tag+1n),b);}
    case 'fixed32':{const b=Buffer.alloc(4);b.writeUInt32LE(Number(value));return cat(varint(tag+5n),b);}
    case 'sint32':return cat(varint(tag),varint((BigInt(value)<<1n)^(BigInt(value)>>31n)));
    case 'bool':return cat(varint(tag),varint(value?1:0));
    default:return cat(varint(tag),varint(value));
    }
}
function model(name){const m=models.get(name),vals=m.fields.map(fieldValue);return {expr:`Fpp.${name}(${m.fields.map((f,i)=>'`'+f.name+'`: '+vals[i].expr).join(', ')})`,value:cat(...m.fields.map((f,i)=>fieldBytes(f,vals[i].value)))};}
function variant(name,v){const value=scalar(v.type);return {expr:`Fpp.${name}.${lower(v.name)}(${value.expr})`,value:fieldBytes(v,value.value)};}
let code='// Generated from Android fields; expected bytes use an independent Node encoder.\nimport XCTest\nimport Foundation\n@testable import FarwingProtocol\n\nfinal class AllFppMessagesTests: XCTestCase {\n';
code+=`    private func golden<M: ProtoMessage>(_ message: M, _ hex: String, file: StaticString = #filePath, line: UInt = #line) throws {\n        let expected = try FarwingCrypto.unhex(hex)\n        XCTAssertEqual(message.encode(), expected, file: file, line: line)\n        XCTAssertEqual(try M.decode(expected), message, file: file, line: line)\n        XCTAssertEqual(try M.decode(expected + Data([0xf8,0xff,0x7f,0x49])), message, file: file, line: line)\n    }\n`;
for(const m of schema.models){const v=model(m.name);code+=`    func test${m.name}() throws {\n        try golden(${v.expr}, "${hex(v.value)}")\n        XCTAssertEqual(try Fpp.${m.name}.decode(Data()), Fpp.${m.name}())\n    }\n`;}
let variants=0;for(const u of schema.unions)for(const v of u.variants){const val=variant(u.name,v);code+=`    func test${u.name}${v.name}() throws { try golden(${val.expr}, "${hex(val.value)}") }\n`;variants++;}
for(const e of schema.enums)code+=`    func test${e.name}Values() { XCTAssertEqual(Fpp.${e.name}.allCases.map(\\.rawValue), [${e.cases.map(c=>c.value).join(',')}]) }\n`;
code+='}\n';fs.mkdirSync(base+'Tests/FarwingProtocolTests',{recursive:true});fs.writeFileSync(base+'Tests/FarwingProtocolTests/AllFppMessagesTests.swift',code);
const json=JSON.parse(fs.readFileSync(base+'Tools/json-schema.json'));
function find(list,ns,type){return list.find(x=>x.ns===ns&&x.name===type)||list.find(x=>x.name===type);}
function jsonValue(type,ns){
    type=type.replace(/\?$/,'');
    if(type.startsWith('List<'))return [jsonValue(type.slice(5,-1),ns)];
    if(type.startsWith('Map<'))return {a:jsonValue(type.slice(type.indexOf(',')+1,-1).trim(),ns)};
    if(type==='String')return '设备🙂';if(type==='Boolean')return true;if(['UInt','ULong','Int','Long'].includes(type))return 123;if(type==='Float')return 1.25;if(type==='Platform')return 'ios';if(type==='JsonElement')return {z:[true,7,'设备'],a:null};
    const en=find(json.enums,ns,type);if(en)return en.cases[0].wire;
    const m=find(json.models,ns,type);if(m)return jsonModel(m);
    throw Error('Unknown JSON type '+ns+'.'+type);
}
function jsonModel(m){return Object.fromEntries(m.fields.map(f=>[f.wire,jsonValue(f.type,m.ns)]));}
let jcode='// Complete JSON field/coding-key/default coverage against Android DTO schemas.\nimport XCTest\nimport Foundation\n@testable import FarwingProtocol\n\nfinal class AllJsonDtosTests: XCTestCase {\n';
for(const m of json.models){const value=jsonModel(m);const required=m.fields.filter(f=>f.required||f.default===undefined&&!f.type.endsWith('?')).map(f=>f.wire);
jcode+=`    func test${m.ns}${m.name}() throws {\n        let bytes = Data(#"${JSON.stringify(value)}"#.utf8)\n        let decoded = try WireJson.decode(${m.ns}.${m.name}.self, from: bytes)\n        XCTAssertEqual(try WireJson.value(decoded, encodeDefaults: true), try WireJson.decode(JSONValue.self, from: bytes))\n        var object = try XCTUnwrap(try JSONSerialization.jsonObject(with: bytes) as? [String: Any])\n        object["future_unknown"] = ["nested":true]\n        XCTAssertEqual(try WireJson.decode(${m.ns}.${m.name}.self, from: JSONSerialization.data(withJSONObject: object)), decoded)\n`;
if(required.length)jcode+=`        for key in ${JSON.stringify(required)} {\n            var missing = object; missing.removeValue(forKey: key)\n            XCTAssertThrowsError(try WireJson.decode(${m.ns}.${m.name}.self, from: JSONSerialization.data(withJSONObject: missing)))\n        }\n`;
else jcode+=`        XCTAssertNoThrow(try WireJson.decode(${m.ns}.${m.name}.self, from: Data("{}".utf8)))\n`;
jcode+='    }\n';}
for(const e of json.enums)jcode+=`    func test${e.ns}${e.name}WireValues() { XCTAssertEqual(${e.ns}.${e.name}.allCases.map(\\.rawValue), ${JSON.stringify(e.cases.map(c=>c.wire))}) }\n`;
jcode+='}\n';fs.writeFileSync(base+'Tests/FarwingProtocolTests/AllJsonDtosTests.swift',jcode);
console.log(`Generated ${schema.models.length} protobuf model, ${variants} oneof variant, ${schema.enums.length} protobuf enum, ${json.models.length} JSON DTO and ${json.enums.length} JSON enum tests.`);
