// Optional development-only check. No npm dependency is part of the Swift package.
// Usage: node Tools/check-swift-syntax.cjs <temporary npm node_modules directory>
const fs = require('node:fs'), path = require('node:path');
const modules = process.argv[2];
if (!modules) throw Error('Pass the directory containing web-tree-sitter@0.20.8 and tree-sitter-wasms@0.1.13');
const Parser = require(path.join(modules,'web-tree-sitter'));
function walk(dir) { return fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>e.isDirectory() ? (['.build','build','.swiftpm','node_modules'].includes(e.name) ? [] : walk(path.join(dir,e.name))) : e.name.endsWith('.swift') ? [path.join(dir,e.name)] : []); }
(async()=>{
    await Parser.init(); const language=await Parser.Language.load(path.join(modules,'tree-sitter-wasms/out/tree-sitter-swift.wasm'));
    const parser=new Parser(); parser.setLanguage(language); let count=0,errors=0;
    for (const file of walk(process.argv[3] ? path.resolve(process.argv[3]) : path.join(__dirname,'..'))) {
        const source=fs.readFileSync(file,'utf8'),tree=parser.parse(source);count++;
        function visit(node) {
            if((node.type==='ERROR'||node.isMissing()) && !node.children.some(c=>c.hasError())) { console.log(`${path.relative(path.join(__dirname,'..'),file)}:${node.startPosition.row+1}:${node.startPosition.column+1}: ${node.type} ${JSON.stringify(source.slice(node.startIndex,node.endIndex).slice(0,180))}`);errors++;return; }
            for(const child of node.children) visit(child);
        }
        visit(tree.rootNode);tree.delete();
    }
    console.log(`${count} Swift files parsed; ${errors} grammar findings (not a type check).`);process.exitCode=errors?1:0;
})();
