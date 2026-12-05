// Static audit only: this does not replace the Apple SDK compiler or XCTest.
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {wrappedMultiBindings,unsupportedIosApis,inheritedViewProperties,untypedRtcVoid,webRtcObjectIdentity} from './swift-source-audit.mjs';
const ios = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../..');
const core = path.join(ios, 'Packages/FarwingCore/Sources');
function walk(dir) { return fs.readdirSync(dir, {withFileTypes: true}).filter(e=>!['.build','build','.swiftpm','node_modules'].includes(e.name)).flatMap(e => e.isDirectory() ? walk(path.join(dir,e.name)) : [path.join(dir,e.name)]); }
const protocol = walk(path.join(core,'FarwingProtocol')).filter(f=>f.endsWith('.swift'));
const files = walk(path.join(ios,'FarwingApp')).filter(f=>f.endsWith('.swift'));
const schemas = ['wire-schema.json','json-schema.json'].map(f=>JSON.parse(fs.readFileSync(path.join(ios,'Packages/FarwingCore/Tools',f),'utf8')));
const types = new Map([['Fpp',new Set(schemas[0].models.map(m=>m.name))],...['API','SessionJSON','RealtimeJSON','DirectJSON'].map(ns=>[ns,new Set(schemas[1].models.filter(m=>m.ns===ns).map(m=>m.name))])]);
for(const f of protocol) {
    const code = fs.readFileSync(f,'utf8'); const ns = code.match(/(?:public enum|public extension) (Fpp|API|SessionJSON|RealtimeJSON|DirectJSON)\s*\{/)?.[1];
    if(ns) for(const m of code.matchAll(/\b(?:struct|enum) (\w+)\s*:/g)) types.get(ns).add(m[1]);
}
let errors=0, references=0;
const constants = fs.readFileSync(path.join(core,'FarwingProtocol/FppConstants.swift'),'utf8');
const constantGroups = new Map([...constants.matchAll(/public enum (\w+)(?:\s*:[^{]+)?\s*\{([^}]+)\}/g)].map(m=>[m[1],new Set([...m[2].matchAll(/(?:public static let |case `?)(\w+)/g)].map(v=>v[1]))]));
for(const f of files) {
    const code=fs.readFileSync(f,'utf8');
    function fail(message,index) { console.log(`${path.relative(ios,f)}:${code.slice(0,index).split('\n').length}: ${message}`);errors++; }
    for(const m of code.matchAll(/\b(Fpp|API|SessionJSON|RealtimeJSON|DirectJSON)\.(\w+)/g)) {
        references++; if(!types.get(m[1])?.has(m[2])) fail(`Unknown protocol type ${m[0]}`,m.index);
    }
    for(const m of code.matchAll(/\b(RealtimeType|RealtimeClose|IceNetwork|Caps|FppChannels|FppFeature|ErrorCode|HostEventKind|Limits|ApiPath)\.(\w+)/g)) {
        references++; if(!constantGroups.get(m[1])?.has(m[2])) fail(`Unknown wire constant ${m[0]}`,m.index);
    }
}
const allSwift=walk(ios).filter(f=>f.endsWith('.swift'));
for(const f of allSwift) {
    const code=fs.readFileSync(f,'utf8');
    for(const finding of wrappedMultiBindings(code)) { console.log(`${path.relative(ios,f)}:${code.slice(0,finding.index).split('\n').length}: @${finding.wrapper} requires a single variable declaration`);errors++; }
    for(const finding of unsupportedIosApis(code)) { console.log(`${path.relative(ios,f)}:${code.slice(0,finding.index).split('\n').length}: API requires newer than iOS 16.0: ${finding.api}`);errors++; }
    for(const [check,message] of [[inheritedViewProperties,'UIView subclass shadows an inherited property'],[untypedRtcVoid,'rtcAwait Void result needs an explicit type'],[webRtcObjectIdentity,'WebRTC wrappers must use receiverId/trackId, not object identity']]) {
        for(const finding of check(code)) { console.log(`${path.relative(ios,f)}:${code.slice(0,finding.index).split('\n').length}: ${message}`);errors++; }
    }
}
for(const f of ['project.yml','FarwingApp/Resources/Info.plist','FarwingApp/Resources/Farwing.entitlements','FarwingApp/Resources/FarwingMulticast.entitlements','FarwingApp/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json']) {
    if(!fs.existsSync(path.join(ios,f))) { console.log(`Missing ${f}`);errors++; }
}
const iconDir=path.join(ios,'FarwingApp/Resources/Assets.xcassets/AppIcon.appiconset');
for(const icon of JSON.parse(fs.readFileSync(path.join(iconDir,'Contents.json'))).images) if(icon.filename&&!fs.existsSync(path.join(iconDir,icon.filename))) { console.log(`Missing icon ${icon.filename}`);errors++; }
console.log(`${files.length} App Swift files, ${references} protocol type/constant references, ${allSwift.length} Swift files checked for wrappers/iOS APIs; ${errors} static contract findings.`);
process.exitCode=errors?1:0;
